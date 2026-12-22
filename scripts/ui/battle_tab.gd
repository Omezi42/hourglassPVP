class_name BattleTab
extends Control
## ホームの中央「対戦する」と右「ソロモード」の札(GameDesign.md 9章)。下段は `DeckTab`、左のミッションは `HomeScreen`。
##
## **対局の入口はホームに並べず、押してから選ばせる。**「対戦する」を押すと対局の種類を選ぶ
## モーダル(ランクマッチ / ルームマッチ / CPU戦)、「ソロモード」を押すと遠征 / リーサルパズル / CPU戦の
## モーダルを出す(`HomeModePicker`)。モーダルはヘッダーより手前に出すため、
## `HomeScreen` が `mount_pickers()` で自分の子として預かる。
##
## **クラス名は `BattleTab` のまま変えない。**`scenes/battle_tab.tscn` を
## `scenes/home_screen.tscn` が instance しており、名前を変えると参照の書き換えという
## 実害のある作業を招く(`DeckTab` も同じ)。
##
## **マッチングの待機・成立は持たない**(Architecture.md 6.6節)。
## デッキ選択画面を終えた後は `CardRankedMatchScreen` へ入る。

signal resume_requested(record: Dictionary)
## ランクマッチ(GameDesign.md 28章)。デッキ選択画面を終えたら専用画面へ入る。
signal ranked_match_deck_requested
## ルームマッチの専用画面を開く。デッキ選択もその画面の中で行うため、
## 他の導線と違ってここでデッキ選択画面を挟まない(GameDesign.md 9章)。
signal room_match_requested
signal cpu_match_requested
signal puzzle_requested
signal solo_requested
## 週替わりの遠征(GameDesign.md 27章「週替わりの遠征」)。
signal weekly_solo_requested
## ランク画面(ランキング)。対局の種類を選ぶモーダルの「ランキングを見る」から開く(28章)。
signal rank_requested
## 台座の下の「今日のカード」の1行。図鑑のそのカードの詳細を開く(GameDesign.md 9章)。
signal spotlight_requested(card: CardData)

## 通信待ち中の「...」演出。3個目まで打ってから空に戻る(対局画面の待機表現と統一)。
const BUSY_DOTS_MAX := 3
const BUSY_DOTS_INTERVAL := 0.5
const WAITING_POLL_SECONDS := RankedMatchmakingQueue.WAITING_POLL_SECONDS
const STATUS_FONT := UiPalette.T_SMALL
const PORTRAIT_STATUS_FONT := 24
## 文言の行は背景の絵の上へ直に載るため、暗い縁取りで読めるようにする。
const STATUS_OUTLINE := 6
const STATUS_OUTLINE_COLOR := Color(0, 0, 0, 0.75)

const BATTLE_TITLE := "対戦する"
const RESUME_TITLE := "対局へ戻る"
const RANKED_TITLE := "ランクマッチ"
const EXPEDITION_TITLE := "遠征"
const PUZZLE_TITLE := "リーサルパズル"
const PUZZLE_SUBTITLE := "1手番で仕留める"
const EXPEDITION_NEW := "作戦を選んで出発"
const EXPEDITION_CONTINUE := "続きから進める"
const WEEKLY_NEW := "未挑戦 ・ %s"
const WEEKLY_RUNNING := "%d段目 ・ HP %d"
const WEEKLY_DONE := "%d勝で終了"
const WEEKLY_DONE_RANK := "%d勝で終了 ・ %d位"
const WEEKLY_DONE_OUTSIDE := "%d勝で終了 ・ 圏外"
const MAIN_FONT_SIZE := 40
## 「対戦する」ボタンの見出しの大きさ。
const BATTLE_FONT := UiPalette.T_TITLE
const PORTRAIT_BATTLE_FONT := UiPalette.T_HERO
const PICKER_FONT_SIZE := 30
const PORTRAIT_MARK_SCALE := 1.5
const DISABLED_ALPHA := 0.55
const RANKING_BUTTON_SIZE := Vector2(340, 56)
const SPOTLIGHT_FORMAT := "今日のカード  %s"
const SPOTLIGHT_FONT := UiPalette.T_BODY
const PORTRAIT_SPOTLIGHT_FONT := 24

var _busy := false
var _busy_dots_timer: Timer
var _busy_dot_count := 0
var _status_base_text := ""
## 「対戦する」の下の行に出す待機の文言(通信待ち・デッキ不足の文言が無いときに出す)。
var _waiting_text := ""
var _waiting_timer: Timer
## 切断した対局へ戻れるか(GameDesign.md 11章)。立っている間は「対戦する」を押すと選択を挟まず復帰する。
var _resume_pending := false
var _stand: HomeHourglassStand
var _spotlight_line: Button
var _spotlight_card: CardData
## 読み終えたスポットライトの日(`CardSpotlight.day_key()`)。変わったときだけ読み直す。
var _spotlight_day := ""
var _battle_tile: HomeTile
var _battle_info: RankedEntryInfo
## 待っている人の数。負なら副題を出さない(通信できない)。
var _waiting := -1
var _solo_tile: HomeTile
var _solo_info: SoloEntryInfo
var _battle_picker: HomeModePicker
var _ranked_tile: HomeTile
var _ranked_info: RankedEntryInfo
var _room_tile: HomeTile
var _cpu_tile: HomeTile
var _solo_cpu_tile: HomeTile
var _solo_picker: HomeModePicker
var _expedition_tile: HomeTile
var _weekly_tile: HomeTile
var _weekly_rank_fetching := false
var _puzzle_tile: HomeTile
## 次にやってほしい入口に掛ける印(GameDesign.md 18章)。ホームの札と、開いたモーダルの札に1つずつ。
var _next_mark := NextStepMark.new()
var _picker_mark := NextStepMark.new()
var _portrait := false

@onready var status_label: Label = $Margin/VBox/StatusLabel


func _ready() -> void:
	_busy_dots_timer = Timer.new()
	_busy_dots_timer.wait_time = BUSY_DOTS_INTERVAL
	_busy_dots_timer.timeout.connect(_on_busy_dots_timeout)
	add_child(_busy_dots_timer)
	_waiting_timer = Timer.new()
	_waiting_timer.wait_time = WAITING_POLL_SECONDS
	_waiting_timer.timeout.connect(_refresh_waiting)
	add_child(_waiting_timer)
	_waiting_timer.start()
	_take_over_status_label()
	_build()
	refresh()


## `.tscn` の縦並び(`Margin/VBox`)は、札を絶対座標へ置く構成では使えない。
## **待機中の文言だけを引き取り、残りは捨てる。**`.tscn` そのものは書き換えない。
func _take_over_status_label() -> void:
	var margin: Node = $Margin
	status_label.get_parent().remove_child(status_label)
	add_child(status_label)
	margin.queue_free()
	status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	status_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	status_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	status_label.add_theme_color_override("font_color", UiPalette.SAND_HI)
	status_label.add_theme_color_override("font_outline_color", STATUS_OUTLINE_COLOR)
	status_label.add_theme_constant_override("outline_size", STATUS_OUTLINE)


## 中央は札の枠を持たず、台座の砂時計・段位の帯・「対戦する」ボタンを積む(GameDesign.md 9章)。
func _build() -> void:
	_stand = HomeHourglassStand.new()
	add_child(_stand)
	_build_spotlight_line()
	_battle_info = RankedEntryInfo.new()
	_battle_info.plate = true
	add_child(_battle_info)
	_battle_tile = HomeTile.make(BATTLE_TITLE, "", "", Vector2.ZERO, BATTLE_FONT, true)
	_battle_tile.emblem = null
	_battle_tile.centered = true
	_battle_tile.pressed.connect(_on_battle_pressed)
	add_child(_battle_tile)

	_solo_tile = HomeTile.make("", "", "", Vector2.ZERO, MAIN_FONT_SIZE)
	_solo_tile.emblem = null
	_solo_tile.pressed.connect(_open_picker.bind(false))
	add_child(_solo_tile)
	_solo_info = SoloEntryInfo.new()
	_solo_tile.add_child(_solo_info)
	_build_battle_picker()
	_build_solo_picker()
	for info: Control in [_solo_info, _ranked_info]:
		# 札の大きさはモーダル側・向きの切り替えで変わる。中身は札いっぱいに追わせる。
		info.anchor_right = 1.0
		info.anchor_bottom = 1.0
	move_child(status_label, get_child_count() - 1)
	_layout()


## 文字だけの1行(入口の強弱の3段目)。背景の絵へ直に載るため、待機の行と同じ縁取りを付ける。
func _build_spotlight_line() -> void:
	_spotlight_line = Button.new()
	_spotlight_line.flat = true
	_spotlight_line.visible = false
	_spotlight_line.focus_mode = Control.FOCUS_NONE
	_spotlight_line.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_spotlight_line.add_theme_color_override("font_color", UiPalette.SAND_HI)
	for state in ["font_hover_color", "font_pressed_color", "font_hover_pressed_color"]:
		_spotlight_line.add_theme_color_override(state, UiPalette.GOLD_HI)
	_spotlight_line.add_theme_color_override("font_outline_color", STATUS_OUTLINE_COLOR)
	_spotlight_line.add_theme_constant_override("outline_size", STATUS_OUTLINE)
	_spotlight_line.pressed.connect(
		func() -> void:
			if _spotlight_card != null:
				spotlight_requested.emit(_spotlight_card)
	)
	add_child(_spotlight_line)


## 「対戦する」を押したあとに選ぶ3つ(9章)。ランクマッチは段位を、残りは副題を持つ。
func _build_battle_picker() -> void:
	_battle_picker = HomeModePicker.make("対局の種類を選ぶ")
	_battle_picker.closed.connect(_on_picker_closed)
	_ranked_tile = HomeTile.make("", "", "", Vector2.ZERO, PICKER_FONT_SIZE, true)
	_ranked_tile.emblem = null
	_ranked_tile.pressed.connect(func() -> void: ranked_match_deck_requested.emit())
	_ranked_info = RankedEntryInfo.new()
	_ranked_info.head_text = RANKED_TITLE
	_ranked_info.show_well = false
	_ranked_tile.add_child(_ranked_info)
	_battle_picker.add_tile(_ranked_tile)
	# **固定の数を書かない**——ステージを足したときに嘘になる(GameDesign.md 9章)。
	_room_tile = HomeTile.make("ルームマッチ", "合言葉で友達と", "shield", Vector2.ZERO, PICKER_FONT_SIZE)
	_room_tile.pressed.connect(func() -> void: room_match_requested.emit())
	_battle_picker.add_tile(_room_tile)
	_cpu_tile = _make_cpu_tile()
	_battle_picker.add_tile(_cpu_tile)
	var ranking := CodedButton.make("ランキングを見る", RANKING_BUTTON_SIZE)
	ranking.pressed.connect(func() -> void: rank_requested.emit())
	_battle_picker.set_extra_button(ranking)


func _build_solo_picker() -> void:
	_solo_picker = HomeModePicker.make("ソロモード")
	_solo_picker.closed.connect(_on_picker_closed)
	_expedition_tile = HomeTile.make(
		EXPEDITION_TITLE, EXPEDITION_NEW, "", Vector2.ZERO, PICKER_FONT_SIZE, true
	)
	_expedition_tile.emblem = null
	_expedition_tile.pressed.connect(func() -> void: solo_requested.emit())
	_solo_picker.add_tile(_expedition_tile)
	_weekly_tile = HomeTile.make(SoloRun.WEEKLY_NAME, "", "", Vector2.ZERO, PICKER_FONT_SIZE, true)
	_weekly_tile.emblem = null
	_weekly_tile.pressed.connect(func() -> void: weekly_solo_requested.emit())
	_solo_picker.add_tile(_weekly_tile)
	_puzzle_tile = HomeTile.make(
		PUZZLE_TITLE, PUZZLE_SUBTITLE, "sword", Vector2.ZERO, PICKER_FONT_SIZE
	)
	_puzzle_tile.pressed.connect(func() -> void: puzzle_requested.emit())
	_solo_picker.add_tile(_puzzle_tile)
	# CPU戦は「対戦する」とソロモードの両方に置く(GameDesign.md 9章)。
	_solo_cpu_tile = _make_cpu_tile()
	_solo_picker.add_tile(_solo_cpu_tile)


func _make_cpu_tile() -> HomeTile:
	var tile := HomeTile.make("CPU戦", "好きなデッキで1局", "hour", Vector2.ZERO, PICKER_FONT_SIZE)
	tile.pressed.connect(func() -> void: cpu_match_requested.emit())
	return tile


## モーダルはヘッダーより手前に出す必要があるため、ホーム画面の子として預ける。
func mount_pickers(host: Control) -> void:
	for picker in [_battle_picker, _solo_picker]:
		if picker.get_parent() != null:
			picker.get_parent().remove_child(picker)
		host.add_child(picker)


## 縦横が変わったときに `HomeScreen` から呼ばれる(Architecture.md 4.7節)。
func apply_orientation(portrait: bool) -> void:
	_portrait = portrait
	if _battle_tile != null:
		_layout()


func _layout() -> void:
	_next_mark.tag_scale = PORTRAIT_MARK_SCALE if _portrait else 1.0
	_picker_mark.tag_scale = _next_mark.tag_scale
	var status_rect := HomeLayout.status_rect(_portrait)
	_place(_battle_tile, HomeLayout.battle_button_rect(_portrait))
	_place(_battle_info, HomeLayout.rank_plate_rect(_portrait))
	_place(_stand, HomeLayout.hourglass_stand_rect(_portrait))
	_place_spotlight_line()
	HomeTile.set_portrait_text(_battle_tile, _portrait, PORTRAIT_BATTLE_FONT, BATTLE_FONT)
	_solo_info.portrait = _portrait
	_place(_solo_tile, HomeLayout.solo_rect(_portrait))
	# 縦のモーダルでは「ランクマッチ」が横長になり、徽章を右・文字を左に置く組み方へ戻す。見出しは札が描く。
	_ranked_info.tall = not _portrait
	_refresh_battle_title()
	status_label.add_theme_font_size_override(
		"font_size", PORTRAIT_STATUS_FONT if _portrait else STATUS_FONT
	)
	status_label.position = status_rect.position
	status_label.size = status_rect.size
	_battle_picker.apply_orientation(_portrait)
	_solo_picker.apply_orientation(_portrait)


## 押せる範囲は文字の幅だけにし、行の中央へ置く。
func _place_spotlight_line() -> void:
	_spotlight_line.add_theme_font_size_override(
		"font_size", PORTRAIT_SPOTLIGHT_FONT if _portrait else SPOTLIGHT_FONT
	)
	var rect := HomeLayout.spotlight_line_rect(_portrait)
	_spotlight_line.size = Vector2.ZERO
	var fit := _spotlight_line.get_combined_minimum_size()
	_spotlight_line.size = Vector2(fit.x, rect.size.y)
	_spotlight_line.position = Vector2(rect.get_center().x - fit.x * 0.5, rect.position.y)


func _place(tile: Control, rect: Rect2) -> void:
	tile.custom_minimum_size = rect.size
	tile.position = rect.position
	tile.size = rect.size


## 「対戦する」ボタンの見出しと、その下の待機の行。モーダルの横長の札だけは見出しを `HomeTile` が描く。
func _refresh_battle_title() -> void:
	_battle_tile.title = RESUME_TITLE if _resume_pending else BATTLE_TITLE
	if _resume_pending:
		_waiting_text = "途中の対局が残っています"
	elif _waiting > 0:
		_waiting_text = "いま %d人が相手を待っています" % _waiting
	elif _waiting == 0:
		_waiting_text = "待っている間はCPUと対戦できます"
	else:
		_waiting_text = ""
	_battle_tile.queue_redraw()
	_refresh_status_display()
	_ranked_tile.title = RANKED_TITLE if _portrait else ""
	_ranked_tile.queue_redraw()


## 待っている人の数を読む。ホームが見えていないとき・通信できないときは行を隠す。
func _refresh_waiting() -> void:
	if not is_visible_in_tree():
		return
	_refresh_spotlight()
	if NetSession.client == null or not await NetSession.sign_in():
		_waiting = -1
	else:
		_waiting = await RankedMatchmakingQueue.count_waiting(NetSession.client, _uid())
	_refresh_battle_title()


## 正午をまたいだときと、まだ読めていないときだけ読む。読めなければ前の1枚(無ければサンド)のまま。
func _refresh_spotlight() -> void:
	var day := CardSpotlight.day_key()
	if day == _spotlight_day:
		return
	_spotlight_day = day
	var card := await CardSpotlight.fetch(NetSession.client)
	if card == null:
		_spotlight_day = ""
		return
	_show_spotlight(card)


func _show_spotlight(card: CardData) -> void:
	_spotlight_card = card
	SandPalette.set_today(card)
	_stand.set_card(card)
	_spotlight_line.text = SPOTLIGHT_FORMAT % card.display_name
	_spotlight_line.visible = true
	_place_spotlight_line()


func _uid() -> String:
	if NetSession.client != null and NetSession.client.auth != null:
		return NetSession.client.auth.uid
	return ""


func refresh() -> void:
	if _busy:
		return
	var uid := _uid()
	_solo_info.refresh(uid)
	_refresh_solo_picker(uid)
	_refresh_resume()
	_battle_info.refresh()
	_ranked_info.refresh()
	_refresh_waiting()
	# 未保存でもプリセットの「基本」が返るため、常に対戦できる(GameDesign.md 18章)。
	var ready_to_battle: bool = CardDeckSave.selected_deck().size() == MatchState.DECK_SIZE
	_set_battle_disabled(not ready_to_battle)
	_set_status("" if ready_to_battle else "デッキを%d枚にしてください" % MatchState.DECK_SIZE)
	_refresh_next_marks(ready_to_battle and not _resume_pending)


## 今日の1問があるあいだは、リーサルパズルの副題をその状態にする(GameDesign.md 24章)。
func _refresh_solo_picker(uid: String) -> void:
	_expedition_tile.set_subtitle(
		EXPEDITION_NEW if SoloProgress.load_run(uid) == null else EXPEDITION_CONTINUE
	)
	_refresh_weekly_tile(uid)
	var daily := DailyPuzzle.today()
	if daily == null:
		_puzzle_tile.set_subtitle(PUZZLE_SUBTITLE)
		_puzzle_tile.subtitle_accent = false
		return
	var cleared := PuzzleProgress.is_cleared(uid, daily.id)
	_puzzle_tile.set_subtitle(DailyPuzzle.done_line(uid) if cleared else DailyPuzzle.open_line(uid))
	_puzzle_tile.subtitle_accent = not cleared


## 今週の遠征の札の1行。未挑戦 / 遠征中の段とHP / 終えた勝った数と順位(順位は読み込めたときだけ)。
func _refresh_weekly_tile(uid: String) -> void:
	var week := WeeklyExpedition.current_week()
	var result := SoloProgress.weekly_result(uid, week)
	if not result.is_empty():
		var wins := int(result.get("wins", 0))
		_weekly_tile.set_subtitle(_weekly_done_line(week, uid, wins))
		_fetch_weekly_rank(week, uid)
		return
	var run := SoloProgress.weekly_run(uid, week)
	if run == null:
		_weekly_tile.set_subtitle(WEEKLY_NEW % WeeklyExpedition.DEADLINE_TEXT)
		return
	_weekly_tile.set_subtitle(WEEKLY_RUNNING % [run.floor + 1, run.hp])


func _weekly_done_line(week: String, uid: String, wins: int) -> String:
	if not WeeklyBoard.has_cache(week):
		return WEEKLY_DONE % wins
	var rank := WeeklyBoard.cached_rank(week, uid)
	if rank <= 0:
		return WEEKLY_DONE_OUTSIDE % wins
	return WEEKLY_DONE_RANK % [wins, rank]


## 順位は通信で読むため、読み込めたら札の1行だけ差し替える(読めなければ勝った数だけのまま)。
func _fetch_weekly_rank(week: String, uid: String) -> void:
	if uid.is_empty() or WeeklyBoard.has_cache(week) or _weekly_rank_fetching:
		return
	_weekly_rank_fetching = true
	await WeeklyBoard.load_top(week)
	_weekly_rank_fetching = false
	if not WeeklyBoard.has_cache(week) or not is_inside_tree():
		return
	var result := SoloProgress.weekly_result(uid, week)
	if not result.is_empty():
		_weekly_tile.set_subtitle(_weekly_done_line(week, uid, int(result.get("wins", 0))))


## 1局も終えていなければCPU戦、遠征を始めていなければ遠征、今日の1問を解いていなければ
## リーサルパズル(GameDesign.md 18章)。ホームではその入口を含む札に、モーダルではその入口の札に掛ける。
func _refresh_next_marks(enabled: bool) -> void:
	var target := _next_step_tile() if enabled else null
	var home_tile: HomeTile = null
	if target == _cpu_tile:
		home_tile = _battle_tile
	elif target != null:
		home_tile = _solo_tile
	_next_mark.attach_to(home_tile)
	_picker_mark.attach_to(target)


func _next_step_tile() -> HomeTile:
	var uid := _uid()
	if int(MatchStats.totals(uid).get("games", 0)) == 0:
		return _cpu_tile
	if not SoloProgress.has_started(uid):
		return _expedition_tile
	var daily := DailyPuzzle.today()
	if daily != null and not PuzzleProgress.is_cleared(uid, daily.id):
		return _puzzle_tile
	return null


## デッキが要る入口(「対戦する」と、モーダルのランクマッチ / ルームマッチ / CPU戦。CPU戦は両方のモーダル)を押せなくする。
func _set_battle_disabled(disabled: bool) -> void:
	for tile in [_battle_tile, _ranked_tile, _room_tile, _cpu_tile, _solo_cpu_tile]:
		tile.disabled = disabled
	_battle_info.modulate.a = DISABLED_ALPHA if disabled else 1.0
	_ranked_info.modulate.a = _battle_info.modulate.a


## 覚えている対局があるときだけ出す。終わっているかどうかは押した時点で確かめる
## (毎回ホームで通信すると、オフラインでも遊べるという前提を崩すため)。
func _refresh_resume() -> void:
	_resume_pending = not OnlineResume.pending().is_empty()
	_refresh_battle_title()


func _on_battle_pressed() -> void:
	if _resume_pending:
		_on_resume_pressed()
	else:
		_open_picker(true)


func _open_picker(battle: bool) -> void:
	var picker := _battle_picker if battle else _solo_picker
	picker.open()


## 選んだ先へ移るときも、とじるで戻るときも、ホームの札の状態を読み直す。
func _on_picker_closed() -> void:
	refresh()


func _on_resume_pressed() -> void:
	var record := OnlineResume.pending()
	if record.is_empty():
		_refresh_resume()
		return
	_set_busy(true)
	_set_status("前回の対局を確認しています")
	if not await _sign_in_or_fail():
		return
	_busy = false
	_stop_busy_dots()
	resume_requested.emit(record)


func _set_busy(busy: bool) -> void:
	_busy = busy
	_set_battle_disabled(busy)
	if busy:
		_busy_dot_count = 0
		_busy_dots_timer.start()
	else:
		_stop_busy_dots()
		refresh()


## 対局から戻ってきたときに、待機状態(ボタンの無効化)を解く。
func reset_after_match() -> void:
	_set_busy(false)


## 待機中テキストの土台(base)を更新し、末尾のドットと合わせて表示し直す。
func _set_status(text: String) -> void:
	_status_base_text = text
	_refresh_status_display()


func _refresh_status_display() -> void:
	var text := _status_base_text
	if _busy:
		text += ".".repeat(_busy_dot_count)
	status_label.text = _waiting_text if text.is_empty() else text


func _on_busy_dots_timeout() -> void:
	_busy_dot_count = (_busy_dot_count % BUSY_DOTS_MAX) + 1
	_refresh_status_display()


func _stop_busy_dots() -> void:
	_busy_dots_timer.stop()
	_busy_dot_count = 0


func _sign_in_or_fail() -> bool:
	var ok: bool = await NetSession.sign_in()
	if not ok:
		_fail("通信に失敗しました。もう一度お試しください")
	return ok


## 失敗の理由を表示して待機状態を解く。_set_busy(false)は最後にrefresh()を呼んで
## 定型文でstatus_labelを上書きするため、文言はその後に入れないと表示されない。
func _fail(message: String) -> void:
	_set_busy(false)
	status_label.text = message
