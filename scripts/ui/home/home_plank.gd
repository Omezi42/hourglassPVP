class_name HomePlank
extends SinkSlab
## ホームの板「対戦する」(GameDesign.md 9章)。副題の位置に、待っている人の数・途中の対局・通信待ちの文言を出す。
## 途中の対局が残っているときは見出しが「対局へ戻る」になり、押すと選択を挟まず復帰する(11章)。

signal battle_requested
signal resume_requested(record: Dictionary)

const BATTLE := "対戦する"
const RESUME := "対局へ戻る"
const RESUME_NOTE := "途中の対局が残っています"
const CHECKING := "前回の対局を確認しています"
const FAILED := "通信に失敗しました。もう一度お試しください"
const SHORT_DECK := "デッキを%d枚にしてください"
## 通信待ちの「...」。3個目まで打ってから空に戻る。
const DOTS_MAX := 3
const DOTS_SECONDS := 0.5
const RANK_RADIUS := 27.0
const STAR_RADIUS := 0.36
## 見出しと段位の徽章のあいだに空けておく幅。
const RANK_GAP := 14.0
const NOTE_GAP_Y := 10.0
const NOTE_STEP := 8.0

var watch := WaitingWatch.new()
var resuming := false
## デッキが足りていて、対局に入れる。
var ready_to_battle := true
## 上に立つ今日の砂時計。
var rider := _sink.carry()
var _busy := false
var _dots := 0
var _dots_timer := Timer.new()
var _message := ""
var _standing: RankStanding
var _layout: HomeLayout
var _rank := Control.new()


func _init() -> void:
	super()
	label = BATTLE
	_rank.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rank.anchor_right = 1.0
	_rank.anchor_bottom = 1.0
	_rank.draw.connect(_draw_rank)
	add_child(_rank)
	add_child(watch)
	add_child(_dots_timer)
	_dots_timer.wait_time = DOTS_SECONDS
	_dots_timer.timeout.connect(_step_dots)
	watch.counted.connect(_write)
	felt.connect(func() -> void: _rank.position.y = lift())
	pressed.connect(_on_pressed)


func arrange(layout: HomeLayout) -> void:
	_layout = layout
	lay_at(layout.plank, layout.press_zoom())
	rider.at = _share_of(layout.glass_at.x - layout.plank.position.x)
	tracking = layout.plank_tracking
	note_font = layout.plank_note
	note_x = layout.plank_note_x
	note_below = layout.plank_note_x < 0.0
	_fit_label()
	queue_redraw()
	_rank.queue_redraw()


## 上に立つ器の、いまの足元の沈み(下が正)。
func rider_drop() -> float:
	return lift() + _sink.drop_of(rider)


## 段位・途中の対局・デッキの枚数を読み直す。
func refresh() -> void:
	if _busy:
		return
	_message = ""
	_standing = RankStanding.current()
	resuming = not OnlineResume.pending().is_empty()
	# 未保存でもプリセットの「基本」が返るため、常に対戦できる(GameDesign.md 18章)。
	ready_to_battle = CardDeckSave.selected_deck().size() == MatchState.DECK_SIZE
	disabled = not ready_to_battle
	_write()
	_rank.queue_redraw()
	watch.look()


## 対局から戻ってきたときに、待機状態(押せない)を解く。
func reset() -> void:
	_set_busy(false)
	refresh()


func _write() -> void:
	label = RESUME if resuming else BATTLE
	note_is_reason = not ready_to_battle
	_fit_label()
	if _busy:
		note = CHECKING + ".".repeat(_dots)
	elif not _message.is_empty():
		note = _message
	elif not ready_to_battle:
		note = SHORT_DECK % MatchState.DECK_SIZE
	else:
		note = RESUME_NOTE if resuming else watch.line()
	queue_redraw()


## 長い見出し(「対局へ戻る」)が段位の徽章へ届かない大きさにする。
func _fit_label() -> void:
	if _layout == null:
		return
	var px := _layout.plank_font
	var room := _layout.rank_at.x - MAIN_INDENT - RANK_GAP
	var width := SandText.title_width(label, px, tracking)
	font_size = px if width <= room else floori(px * room / width)


func _on_pressed() -> void:
	if not resuming:
		battle_requested.emit()
		return
	var record := OnlineResume.pending()
	if record.is_empty():
		refresh()
		return
	_set_busy(true)
	var signed_in: bool = await NetSession.sign_in()
	_set_busy(false)
	if signed_in:
		resume_requested.emit(record)
	else:
		refresh()
		_message = FAILED
		_write()


func _set_busy(busy: bool) -> void:
	_busy = busy
	_dots = 0
	disabled = busy or not ready_to_battle
	if busy:
		_dots_timer.start()
	else:
		_dots_timer.stop()
	_write()


func _step_dots() -> void:
	_dots = (_dots % DOTS_MAX) + 1
	_write()


func _draw_rank() -> void:
	if _standing == null or _layout == null:
		return
	var palette := SandPalette.today()
	var at := _layout.rank_at
	var radius := RANK_RADIUS
	var plain := TextGlyphs.ui_font()
	var medal := at + Vector2(radius, 0.0)
	RankMedal.draw_medal(_rank, medal, radius, _standing.tier, UiFonts.display_font(plain))
	var foot := at + _layout.rank_name
	var px := _layout.rank_font
	var name := _standing.label()
	var width := SandText.title(_rank, name, foot, px, palette.text)
	var star := px * STAR_RADIUS
	_standing.draw_stars(_rank, foot + Vector2(width + star * 2.0, -star), star, palette)
	var small := _layout.rank_note
	foot.y += small + NOTE_GAP_Y
	var left := HORIZONTAL_ALIGNMENT_LEFT
	SandText.line(_rank, _standing.next_line(), foot, small, palette.soft)
	if _layout.portrait:
		foot.y += small + NOTE_STEP
	else:
		foot.x = size.x - _layout.rank_right
		left = HORIZONTAL_ALIGNMENT_RIGHT
	SandText.line(_rank, _standing.season_line(), foot, small, palette.soft, left)
