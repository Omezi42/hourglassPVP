extends SceneTree
## 窓の合格基準(機械で測れるもの。`SandAudit`)を、窓ごとに縦横で確かめる。
## あわせて、板が砂より上に収まること、窓の端の語とボタンが何にも遮られずに押せること、閉じると下の画面を押せること、
## 板を下へ引いて閉じる・戻ること(横はマウス、縦は指)を見る。
## 対局ログは画面いっぱいに開くので、名前の長いカードを並べて端まで送りながら測る。
## 引数 `-- landscape` / `-- portrait` で向きを絞る(省略で両方)。

const SAVE := "user://audit_decks.json"
const FACE := 1
const MANY := 14
const FEW := 3
## 対局ログに並べる、名前の長いカードの数と、1ターンに出す数。
const LOG_CARDS := 24
const LOG_CARDS_A_TURN := 4
## 窓が閉じ終わるのを待つ上限。
const CLOSE_LIMIT_MSEC := 3000
## 板を引く長さ(砂の上に出ている背丈に対する割合)と、引くコマ数・離す前に止めておく秒数。
const SHORT_PULL := 0.15
const LONG_PULL := 0.6
## 離すと閉じる所を、少しだけ過ぎた長さ。
const JUST_ENOUGH := WindowPull.ENOUGH + 0.05
const PULL_FRAMES := 5
const HOLD_SECONDS := 0.15
## 板の上の縁から、つかむ所まで。
const GRIP_DROP := 10
const SENT := 30
## 同じ所と見なすずれ。
const SAME := 0.5

## `SandAudit` より先に部品を読む(`SandAudit` から読み始めると、終了のときに Godot が落ちる)。
var _parts := SandWord
var _audit: SandAudit
var _stage: SubViewport
var _side := ""
var _portrait := false


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	_audit = SandAudit.new()
	_stage = SubViewport.new()
	root.add_child(_stage)
	CardDeckSave.save_path = SAVE
	var args := OS.get_cmdline_user_args()
	var windows := _windows()
	var expected := 0
	for portrait: bool in [false, true]:
		if args.has("portrait" if not portrait else "landscape"):
			continue
		_portrait = portrait
		_side = "portrait" if portrait else "landscape"
		ScreenOrientation.force_portrait_for_test(portrait)
		_stage.size = ScreenOrientation.base_size()
		for name: String in windows:
			await _audit_window(name, windows[name][0].new(), windows[name][1])
			expected += 1
		expected += await _audit_log()
	ScreenOrientation.force_portrait_for_test(false)
	_audit.finish()
	if _audit.checked != expected:
		_audit.problems.append("測った窓が %d/%d しかない" % [_audit.checked, expected])
	for line in _audit.problems:
		print(line)
	if _audit.problems.is_empty():
		print("window ui audit passed")
	else:
		print("window ui audit FAILED: %d" % _audit.problems.size())
	quit()


## 名前 → [窓の型, 開き方]。
func _windows() -> Dictionary:
	var cards := CardLibrary.sorted_by_cost()
	var deck: Array[CardData] = []
	deck.assign(CardDeckSave.default_deck())
	var plain := func(window: SandWindow) -> void: window.call(&"open")
	return {
		"確認": [ConfirmModal, _open_confirm.bind(false)],
		"取り返せない確認": [ConfirmModal, _open_confirm.bind(true)],
		"知らせ": [ConfirmModal, _open_notice],
		"メニュー": [SettingsPanel, plain],
		"音量": [VolumeWindow, func(window: VolumeWindow) -> void: window.rise()],
		"クレジット": [CreditsWindow, plain],
		"ライセンス": [LicenseWindow, _open_license.bind(LicenseWindow.Tab.ENGINE)],
		"ライセンス 部品": [LicenseWindow, _open_license.bind(LicenseWindow.Tab.PARTS)],
		"ライセンス 書体": [LicenseWindow, _open_license.bind(LicenseWindow.Tab.FONTS)],
		"絞り込み": [CardDeckFilter, plain],
		"プリセット": [CardPresetPicker, plain],
		"共有 渡す": [CardDeckSharePanel, _open_share.bind(deck, 0)],
		"共有 受け取る": [CardDeckSharePanel, _open_share.bind(deck, FACE)],
		"共有 途中": [CardDeckSharePanel, _open_share.bind(deck.slice(0, MANY), 0)],
		"工房": [CraftModal, _open_craft],
		"ミッション": [DailyMissionPanel, plain],
		"お知らせ": [NoticeBoardPanel, _open_notices.bind(0)],
		"プレゼント": [NoticeBoardPanel, _open_notices.bind(FACE)],
		"はじめの7日": [WelcomeDaysPanel, _open_day.bind(1)],
		"テーマを選ぶ日": [WelcomeDaysPanel, _open_day.bind(2)],
		"ログイン": [AccountCredentialDialog, _open_login],
		"CPUの強さ": [CardCpuDifficultyPicker, plain],
		"対局の設定": [CardCpuSettingsPanel, plain],
		"砕けた砂": [CardPileViewer, _open_pile.bind(cards.slice(0, MANY))],
		"1枚": [CardPileViewer, _open_pile.bind(cards.slice(0, 1))],
		"選ぶ": [CardPileViewer, _open_choice.bind(cards.slice(0, FEW))],
		"覚える": [LearnMenu, plain],
		"待つ間のCPU戦": [WaitingCpuPrompt, plain],
		"前のシーズン": [CardSeasonCeremonyPanel, _open_ceremony],
		"収録カード": [ShopSetPreview, _open_set],
	}


func _audit_window(name: String, window: SandWindow, open: Callable) -> void:
	_stage.add_child(window)
	open.call(window)
	SoundBank.wire_tree(window)
	await create_timer(SandWindow.RISE_SECONDS + 0.1).timeout
	var tag := "%s/%s" % [_side, name]
	await _audit.check(tag, window, _portrait)
	_check_above_sand(tag)
	await _check_reachable(tag, window)
	await _check_sent(tag, window)
	await _check_pull(tag, window)
	window.close()
	if window.mouse_behavior_recursive != Control.MOUSE_BEHAVIOR_DISABLED:
		_audit.problems.append("%s: 閉じ始めても下の画面を押せない" % tag)
	# 決まった秒数で見ると、ほかの検査と同時に回して重いときに、閉じる途中を「残る」と読む。
	var limit := Time.get_ticks_msec() + CLOSE_LIMIT_MSEC
	while window.visible and Time.get_ticks_msec() < limit:
		await process_frame
	if window.visible:
		_audit.problems.append("%s: 閉じても残る" % tag)
	window.queue_free()
	await process_frame


## 測ったページの数を返す。
func _audit_log() -> int:
	var log := CardMatchLog.new()
	_stage.add_child(log)
	var layout := CardMatchLayout.portrait_set() if _portrait else CardMatchLayout.landscape()
	log.apply_layout(layout)
	log.set_perspective(MatchState.Side.A)
	_fill_log(log)
	SoundBank.wire_tree(log)
	log.set_open(true)
	await create_timer(SandWindow.RISE_SECONDS + 0.1).timeout
	var pages := ceili(log._list.size.y / log._scroll.size.y)
	for page in pages:
		log._scroll.scroll_vertical = int(page * log._scroll.size.y)
		await process_frame
		await _audit.check("%s/対局ログ%d" % [_side, page + 1], log, _portrait)
	log.queue_free()
	await process_frame
	return pages


func _fill_log(log: CardMatchLog) -> void:
	var cards := CardLibrary.sorted_by_cost().duplicate()
	cards.sort_custom(
		func(a: CardData, b: CardData) -> bool:
			return a.display_name.length() > b.display_name.length()
	)
	for i in range(0, LOG_CARDS, LOG_CARDS_A_TURN):
		var me := (i / LOG_CARDS_A_TURN) % 2
		var foe := MatchState.other_side(me)
		log._append("", "turn", me, -1)
		log._append("", "flip_right", foe, 0, [cards[i]], {"attack": 10, "health": 10})
		for card: CardData in cards.slice(i, i + LOG_CARDS_A_TURN):
			log._append("", "play", me, 0, [card])
			log._append("", "attack", me, 0, [card, cards[i]])
			log._append("", "death", foe, -1, [cards[i]])
		log._append("", "damage", foe, -1, [], {"amount": 12, "left": 10})
		log._append("", "heal", me, -1, [], {"amount": 11, "left": 25})
	log._append("", "end", 0, -1, [], {"heading": "あなたの勝利", "reason": "疲労で相手のHPが0"})


## 少し引いて離すと戻り、大きく引いて離すと閉じる。閉じさせない窓は、大きく引いても戻る。
func _check_pull(tag: String, window: SandWindow) -> void:
	var home := window._plate.position
	var at := window._plate.global_position
	at += Vector2(window._plate.size.x * 0.5, window.px(GRIP_DROP))
	await _pull(at, window.standing() * SHORT_PULL)
	if window._plate.position.y <= home.y:
		_audit.problems.append("%s: 引いても板が付いてこない" % tag)
	_touch(at + Vector2(0.0, window.standing() * SHORT_PULL), false)
	await _until_still(window)
	if not window.is_open() or _is_off(window, home):
		_audit.problems.append("%s: 少し引いて離しても、元の高さへ戻らない" % tag)
	var leaves := window.can_leave()
	await _pull(at, window.standing() * JUST_ENOUGH + WindowPull.SLACK)
	_check_told(tag, window, leaves)
	_drag(at + Vector2(0.0, window.standing() * LONG_PULL), window.standing() * LONG_PULL)
	await create_timer(HOLD_SECONDS).timeout
	_check_told(tag, window, leaves)
	_touch(at + Vector2(0.0, window.standing() * LONG_PULL), false)
	if window.is_open() == leaves:
		_audit.problems.append("%s: 大きく引いて離しても%s" % [tag, "閉じない" if leaves else "閉じてしまう"])
	if not leaves:
		await _until_still(window)
		if _is_off(window, home):
			_audit.problems.append("%s: 閉じない窓の板が、元の高さへ戻らない" % tag)


## 離すと閉じる合図が、閉じるときだけ、砂に隠れない所に出ている。
func _check_told(tag: String, window: SandWindow, leaves: bool) -> void:
	var word := window.leave_word()
	if word == null:
		if leaves:
			_audit.problems.append("%s: 離すと閉じる所まで引いても、合図の字が無い" % tag)
		return
	if word.chosen != leaves:
		_audit.problems.append("%s: 離すと閉じる合図が、閉じるかどうかと食い違う" % tag)
	elif leaves and (not word.is_visible_in_tree() or _is_buried(word, window)):
		_audit.problems.append("%s: 離すと閉じる合図の「%s」が砂に隠れる" % [tag, word.label])
	elif leaves and _touches_title(word, window):
		_audit.problems.append("%s: 離すと閉じる合図の「%s」が見出しと重なる" % [tag, word.label])


func _touches_title(word: SandWord, window: SandWindow) -> bool:
	var wide := SandText.title_width(window.title, window._title_px(), SandWindow.TITLE_TRACKING)
	return not window.title.is_empty() and word.position.x < window._pad() + wide


func _is_buried(word: SandWord, window: SandWindow) -> bool:
	return word.get_global_rect().end.y > window._crest()


## 途中まで送ってある一覧の上から引いても、板は動かない。
func _check_sent(tag: String, window: SandWindow) -> void:
	for found: ScrollContainer in window.find_children("*", "ScrollContainer", true, false):
		found.scroll_vertical = SENT
		if not found.is_visible_in_tree() or found.scroll_vertical <= 0:
			continue
		var at := found.get_global_rect().get_center()
		var home := window._plate.position
		await _pull(at, window.standing() * SHORT_PULL)
		if _is_off(window, home):
			_audit.problems.append("%s: 文を送っている指で、板が動く" % tag)
		_touch(at, false)
		found.scroll_vertical = 0
		await process_frame
		return


## 押して下へ引き、止めておく。離すのは呼んだ側。
func _pull(at: Vector2, by: float) -> void:
	_touch(at, true)
	for i in range(1, PULL_FRAMES + 1):
		_drag(at + Vector2(0.0, by * i / PULL_FRAMES), by / PULL_FRAMES)
		await process_frame
	await create_timer(HOLD_SECONDS).timeout


func _touch(at: Vector2, pressed: bool) -> void:
	if _portrait:
		var touch := InputEventScreenTouch.new()
		touch.position = at
		touch.pressed = pressed
		_stage.push_input(touch, true)
		return
	var button := InputEventMouseButton.new()
	button.button_index = MOUSE_BUTTON_LEFT
	button.pressed = pressed
	button.position = at
	button.global_position = at
	_stage.push_input(button, true)


func _drag(at: Vector2, by: float) -> void:
	if _portrait:
		var drag := InputEventScreenDrag.new()
		drag.position = at
		drag.relative = Vector2(0.0, by)
		_stage.push_input(drag, true)
		return
	var motion := InputEventMouseMotion.new()
	motion.position = at
	motion.global_position = at
	motion.relative = Vector2(0.0, by)
	motion.button_mask = MOUSE_BUTTON_MASK_LEFT
	_stage.push_input(motion, true)


## 板が `home` からずれているか。
func _is_off(window: SandWindow, home: Vector2) -> bool:
	return window._plate.position.distance_to(home) > SAME


func _until_still(window: SandWindow) -> void:
	var limit := Time.get_ticks_msec() + CLOSE_LIMIT_MSEC
	while window._pull._mode != WindowPull.Mode.REST and Time.get_ticks_msec() < limit:
		await process_frame


## 語とボタンの真ん中へカーソルを置き、手前の砂などに遮られていないかを見る。
func _check_reachable(tag: String, window: SandWindow) -> void:
	var taps: Array[SandTap] = [window._close_word, window._go]
	taps.append_array(window._sides)
	for tap in taps:
		if not tap.is_visible_in_tree() or tap.disabled:
			continue
		var at := tap.get_global_rect().get_center()
		if tap == window._go:
			at.y = tap.global_position.y + window._go.text_height * 0.5
		var move := InputEventMouseMotion.new()
		move.position = at
		move.global_position = at
		_stage.push_input(move, true)
		await process_frame
		var label := window._go.title if tap == window._go else (tap as SandWord).label
		if _stage.gui_get_hovered_control() != tap:
			_audit.problems.append("%s: 「%s」の真ん中を押せない" % [tag, label])


func _check_above_sand(tag: String) -> void:
	var crest := SandWindow.PORTRAIT_CREST if _portrait else SandWindow.CREST
	for text: Dictionary in _audit.texts():
		if (text["rect"] as Rect2).end.y > crest:
			_audit.problems.append("%s: 文字「%s」が砂に隠れる" % [tag, text["name"]])


func _open_confirm(window: ConfirmModal, danger: bool) -> void:
	window.open_confirm("デッキの削除", "「砂嵐の前」を削除します。元に戻せません", "削除する", "やめる", danger)


func _open_notice(window: ConfirmModal) -> void:
	window.open_notice("つながりませんでした", "少し待ってから、もう一度ためしてください", "閉じる")


func _open_share(window: CardDeckSharePanel, deck: Array[CardData], face: int) -> void:
	window.open(deck, "砂嵐の前")
	window._show_face(face)


func _open_craft(window: CraftModal) -> void:
	for card in CardLibrary.sorted_by_cost():
		if CraftModal.craftable(card):
			window.open(card)
			return


func _open_license(window: LicenseWindow, tab: LicenseWindow.Tab) -> void:
	window.open()
	window._on_tab(tab)


func _open_notices(window: NoticeBoardPanel, tab: int) -> void:
	window.open()
	window._on_tab(tab)


func _open_day(window: WelcomeDaysPanel, day: int) -> void:
	window.open_day(day)


func _open_login(window: AccountCredentialDialog) -> void:
	window.open(0, 120)


func _open_pile(window: CardPileViewer, cards: Array[CardData]) -> void:
	window.open_pile("砕けた砂", cards)


func _open_choice(window: CardPileViewer, cards: Array[CardData]) -> void:
	var all: Array[int] = []
	all.assign(range(cards.size()))
	var skip := func() -> void: pass
	window.open_choice("スコープ", "墓地へ置くなら、選んでください", cards, all, skip.unbind(1), skip, "そのままにする")


func _open_ceremony(window: CardSeasonCeremonyPanel) -> void:
	window.open({"peak_tier": "silver2", "reward": 300})


func _open_set(window: ShopSetPreview) -> void:
	window.open_set(WelcomeDays.theme_choices().front())
