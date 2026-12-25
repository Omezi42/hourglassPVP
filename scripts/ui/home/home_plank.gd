class_name HomePlank
extends SandSlab
## ホームの板「対戦する」(GameDesign.md 9章)。副題の位置に、待っている人の数・途中の対局・通信待ちの文言を出す。
## 途中の対局が残っているときは見出しが「対局へ戻る」になり、押すと選択を挟まず復帰する(11章)。

signal battle_requested
signal resume_requested(record: Dictionary)
## 沈む・跳ねる勢いで、上に立つ器の中が揺れる(回る速さ)。
signal shook(speed: float)
## 跳ねて板を離れた器が、板へ戻った。
signal rider_landed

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
## 沈む深さと砂の量を決めた板の高さ。向きで高さが変わるときは、その比で変える。
const PRESS_TALL := 112.0
const PRESS_DEEP := 14.0
const SHAKE_DOWN := 0.9
const SHAKE_POP := 2.4
## 傾いているあいだ、上の面の奥と手前の縁に重ねるぼかした線(板の上端からの高さ・半分の太さ)。細い線が段に見えるため。
const RIMS: Array[Vector2] = [Vector2(-MAIN_LIP, 1.8), Vector2(0.7, 2.0)]
## 線の色を、板の色からどれだけ砂色へ寄せるか。
const RIM_WARMTH: Array[float] = [0.10, 0.78]

var watch := WaitingWatch.new()
var resuming := false
## デッキが足りていて、対局に入れる。
var ready_to_battle := true
## 板に押された砂。手前の砂より前の層へ、画面が置く。
var sand := PlankSand.new()
var _busy := false
var _dots := 0
var _dots_timer := Timer.new()
var _message := ""
var _standing: RankStanding
var _layout: HomeLayout
var _rank := Control.new()
var _rim := Control.new()
var _sink := PlankPress.new()
## 押して離したことが決まった。
var _fired := false
var _inside := false


func _init() -> void:
	super()
	kind = Kind.MAIN
	label = BATTLE
	for part: Control in [_rim, _rank]:
		part.mouse_filter = Control.MOUSE_FILTER_IGNORE
		part.anchor_right = 1.0
		part.anchor_bottom = 1.0
		add_child(part)
	_rim.draw.connect(_draw_rim)
	_rank.draw.connect(_draw_rank)
	add_child(watch)
	add_child(_dots_timer)
	_dots_timer.wait_time = DOTS_SECONDS
	_dots_timer.timeout.connect(_step_dots)
	watch.counted.connect(_write)
	felt.connect(_on_felt)
	button_up.connect(_on_up)
	gui_input.connect(_on_input)
	pressed.connect(_on_pressed)
	_sink.landed.connect(func() -> void: rider_landed.emit())


## `_init` で切っても、準備ができたときにエンジンが有効へ戻す。
func _ready() -> void:
	set_process(false)


func arrange(layout: HomeLayout) -> void:
	_layout = layout
	size = layout.plank.size
	pivot_offset = size * 0.5
	sand.zoom = size.y / PRESS_TALL
	_sink.deep = PRESS_DEEP * sand.zoom
	_sink.half = size.x * 0.5
	_sink.rider = _share_of(layout.glass_at.x - layout.plank.position.x)
	_lie_flat()
	tracking = layout.plank_tracking
	note_font = layout.plank_note
	note_x = layout.plank_note_x
	note_below = layout.plank_note_x < 0.0
	_fit_label()
	queue_redraw()
	_rank.queue_redraw()
	_rim.queue_redraw()


## 上に立つ器の、いまの足元の沈み(下が正)と傾き。
func rider_drop() -> float:
	return lift() + _sink.rider_drop()


func rider_lean() -> float:
	return _sink.rider_lean()


## 端が1px動くほど傾いているか(0〜1)。
func slant() -> float:
	return minf(absf(_sink.tilt()) * _sink.half, 1.0)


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


func _process(delta: float) -> void:
	# 押しているあいだに押せなくなると、離した知らせが届かない。
	if disabled and _sink.held:
		_let_go()
	_sink.advance(delta)
	if _sink.is_still():
		_lie_flat()
		return
	_lay()


func _lie_flat() -> void:
	_sink.settle()
	set_process(false)
	_lay()


func _lay() -> void:
	if _layout == null:
		return
	position = _layout.plank.position + Vector2(0.0, _sink.depth())
	rotation = _sink.tilt()
	_rim.modulate.a = slant()
	sand.heap(_finger_x(), _sink.share())
	felt.emit()


func _on_felt() -> void:
	_rank.position.y = lift()
	_rim.position.y = lift()


func _press_down(at: float) -> void:
	_fired = false
	_inside = true
	_sink.grip(_share_of(at))
	reach.y = _sink.deep * (1.0 + PlankPress.TILT)
	sand.push_out(_finger_x())
	shook.emit(-SHAKE_DOWN * _side())
	set_process(true)


## 押したまま外へずらすと、離す前から浮き上がる。
## 押したことをここで受けるのは、押したまま隠れた次の1回だけ `button_down` が出ないため。
func _on_input(event: InputEvent) -> void:
	var button := event as InputEventMouseButton
	if button != null and button.pressed and button.button_index == MOUSE_BUTTON_LEFT:
		if not disabled:
			_press_down(button.position.x)
		return
	var motion := event as InputEventMouseMotion
	if motion == null or not _sink.held:
		return
	var inside := _has_point(motion.position)
	_sink.move(_share_of(motion.position.x), inside)
	if inside != _inside:
		_inside = inside
		_aim_press(float(inside))
		_aim_hover(float(inside))


## `pressed` は `button_up` より先に出る。
func _on_up() -> void:
	_let_go()
	if not _fired:
		return
	sand.shake_off(_finger_x(), _layout.plank.position.x, size.x)
	shook.emit(SHAKE_POP * _side())


func _let_go() -> void:
	reach.y = 0.0
	_sink.let_go(_fired)


## 隠れると、離した知らせが届かないことがある。
func _settle() -> void:
	super()
	if not is_visible_in_tree():
		reach.y = 0.0
		_lie_flat()


func _share_of(x: float) -> float:
	return x / _sink.half - 1.0


## 指が、上に立つ器の右(1)か左(-1)か。
func _side() -> float:
	return signf(_sink.finger - _sink.rider)


func _finger_x() -> float:
	return _layout.plank.position.x + (_sink.finger + 1.0) * _sink.half


func _on_pressed() -> void:
	_fired = true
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


func _draw_rim() -> void:
	var palette := SandPalette.today()
	for i in RIMS.size():
		var y := RIMS[i].x
		var inset := -y * LIP_INSET if y < 0.0 else 0.0
		var color := palette.plate_top.lerp(palette.accent, RIM_WARMTH[i])
		var clear := Color(color, 0.0)
		for way: float in [-1.0, 1.0]:
			var edge := y + way * RIMS[i].y
			var points := PackedVector2Array(
				[
					Vector2(inset, edge),
					Vector2(size.x - inset, edge),
					Vector2(size.x - inset, y),
					Vector2(inset, y),
				]
			)
			var colors := PackedColorArray([clear, clear, color, color])
			ShapePaint.polygon(_rim.get_canvas_item(), points, colors)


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
