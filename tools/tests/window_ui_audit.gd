extends SceneTree
## 窓の合格基準(機械で測れるもの。`SandAudit`)を、窓ごとに縦横で確かめる。
## あわせて、板が砂より上に収まること、閉じると下の画面を押せることを見る。
## 引数 `-- landscape` / `-- portrait` で向きを絞る(省略で両方)。

const SAVE := "user://audit_decks.json"
const FACE := 1
const MANY := 14
const FEW := 3
## 窓が閉じ終わるのを待つ上限。
const CLOSE_LIMIT_MSEC := 3000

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
			window.open(card, true)
			return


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
