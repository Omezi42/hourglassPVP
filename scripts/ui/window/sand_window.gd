class_name SandWindow
extends Control
## 窓(GameDesign.md 9章「窓」/ Architecture.md 10.26節)。いまの画面を夜の色で沈め、手前の砂から黒い板が
## 立ち上がる。閉じると板は砂へ沈む。いまの画面へ必ず戻る、小さな用事に使う。
##
## 継いだ側は `_fill()` で中身を `body` へ足し、いま押す1手を `set_go()`、控えの1手を `set_side()` で決める。
## 中身は、開くときと縦横が変わったときに作り直す。長さは横の基準で書き、縦では `unit` 倍にする。

signal closed

const POSE := "window"
const DIM_ALPHA := 0.72
const RISE_SECONDS := 0.26
const SINK_SECONDS := 0.18
const UNIT_PORTRAIT := 1.4
## 砂の上の端(板が砂へ入る高さ)と、砂の下に隠れる板の深さ。
const CREST := 646.0
const PORTRAIT_CREST := 1182.0
const BURIED := 60.0
const SAND_RISE := 90.0
const TOP_MARGIN := 26.0
const PORTRAIT_TOP_MARGIN := 56.0
const PORTRAIT_SIDE := 24.0
const LIP := 9.0
const PAD := 34.0
const PAD_PORTRAIT := 22.0
const HEAD_BASE := 47.0
const HEAD := 70.0
const HEAD_BARE := 26.0
const TITLE_PX := 27
const TITLE_TRACKING := 1.0
const TITLE_GAP := 20.0
const CLOSE := "閉じる"
const CLOSE_PX := 16
const TOUCH := Vector2(20.0, 18.0)
const FOOT := 72.0
const FOOT_GAP := 20.0
const FOOT_BARE := 26.0
const GO_PX := 27
const GO_NOTE_PX := 14
const GO_TRACKING := 3.0
const GO_PAD := 46.0
const GO_MIN := 210.0
const GO_SLANT := 26.0
const GO_BASE := -1.0
const GO_NOTE_BASE := 21.0
const SIDE_PX := 17
const SIDE_GAP := 34.0
const ROW_GAP := 10
## 選ぶ行(`pair()`)どうしの間。行の高さに押せる余白が入っているので詰める。
const LINE_GAP := 2
const CAPTION_PX := 15
const BASELINE := 0.36
const DUST := 46
const DUST_SPEED := -90.0
const DUST_SPREAD := Vector2(120.0, 60.0)
const DUST_LIFE := 0.6

static var _sand: SandScene

var title := ""
## 横の画面での板の幅。縦では画面の幅いっぱいにする。
var wide := 520.0
var portrait := false
var unit := 1.0
var body := VBoxContainer.new()
var _dim := ColorRect.new()
var _plate := Control.new()
var _face := PaintedShape.new(_paint_plate)
var _scroll := ScrollContainer.new()
var _foot := Control.new()
var _go := SandGo.new()
var _go_action := Callable()
var _sides: Array[SandWord] = []
var _side_texts: Array = []
var _close_word := SandWord.make(CLOSE, SandWord.On.NIGHT)
var _drift := SandDrift.new()
var _grains := SandGrains.new()
var _rise: Tween
var _risen := 0.0
var _closing := false
## 押すと `dismiss()` する控えの1手(「やめる」)。
var _leave: SandWord
## 「閉じる」を出していない窓を下へ引いて、離すと閉じる所まで来たときだけ、見出しの右に出る字。
## 「やめる」のある窓では同じ「やめる」、ほかは「閉じる」。
var _leave_sign := SandWord.make("", SandWord.On.NIGHT)
var _pull := WindowPull.new(self)


func _init() -> void:
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP
	_dim.mouse_filter = Control.MOUSE_FILTER_STOP
	_dim.gui_input.connect(_on_dim_input)
	_plate.mouse_filter = Control.MOUSE_FILTER_STOP
	_foot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	TouchScroll.enable(_scroll)
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.add_child(body)
	_go.pressed.connect(func() -> void: _go_action.call())
	_close_word.pressed.connect(dismiss)
	_leave_sign.visible = false
	_leave_sign.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for part: CanvasItem in [_face, _scroll, _go, _foot, _close_word, _leave_sign]:
		_plate.add_child(part)
	for part: CanvasItem in [_dim, _plate, _drift, _grains]:
		add_child(part)
	add_child(_pull)


func _ready() -> void:
	PortraitModal.watch(self, refill)
	EscClose.attach(self, dismiss)


## 板を立ち上げる。
func rise() -> void:
	refill()
	_closing = false
	visible = true
	mouse_behavior_recursive = Control.MOUSE_BEHAVIOR_INHERITED
	_stop()
	_rise = create_tween().set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	_rise.tween_method(_stand, 0.0, 1.0, RISE_SECONDS)
	_blow()


## 板を砂へ沈める。沈み始めた瞬間から、下の画面を押せる。
func close() -> void:
	if not visible or _closing:
		return
	_closing = true
	mouse_behavior_recursive = Control.MOUSE_BEHAVIOR_DISABLED
	_stop()
	if _pull.sink():
		return
	_rise = create_tween().set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_CUBIC)
	_rise.tween_method(_stand, _risen, 0.0, SINK_SECONDS)
	_rise.tween_callback(_gone)


## 板の外・Esc・「閉じる」・下へ払って閉じる。閉じるほかにすることがある窓は、継いだ側で足す。
func dismiss() -> void:
	if can_leave():
		close()


## いま `dismiss()` で閉じられるか。
func can_leave() -> bool:
	return true


func is_open() -> bool:
	return visible and not _closing


## 中身を作り直して、板の大きさを合わせる。
func refill() -> void:
	_pull.reset()
	portrait = ScreenOrientation.is_portrait()
	unit = UNIT_PORTRAIT if portrait else 1.0
	for child in body.get_children():
		body.remove_child(child)
		child.queue_free()
	for word in _sides:
		word.queue_free()
	_sides.clear()
	_leave = null
	_leave_sign.label = CLOSE
	_go.visible = false
	_go.danger = false
	_go_action = Callable()
	_close_word.visible = true
	body.add_theme_constant_override("separation", px(ROW_GAP))
	_fill()
	fit()


## 継いだ側が、中身を足す。
func _fill() -> void:
	pass


## 横の基準の長さを、いまの向きの長さにする。
func px(base: float) -> int:
	return roundi(base * unit)


## 中身を置ける幅。
func room() -> float:
	return _plate_width() - _pad() * 2.0


func set_go(text: String, action: Callable, note := "") -> void:
	_go.visible = true
	_go.disabled = false
	_go.title = text
	_go.note = note
	_go_action = action


## 押せるか、押せないならその理由。
func allow_go(allowed: bool, note := "") -> void:
	_go.disabled = not allowed
	_go.note = note
	_go.queue_redraw()


## 取り返せない1手にする。
func warn_go() -> void:
	_go.danger = true


## 控えの1手。左から並ぶ。
func set_side(text: String, action: Callable) -> SandWord:
	var word := SandWord.make(text, SandWord.On.NIGHT)
	word.pressed.connect(action)
	_foot.add_child(word)
	_sides.append(word)
	if action == dismiss:
		_leave = word
		_leave_sign.label = text
	return word


## 「閉じる」を出さない(控えの1手が同じ役目を持つとき)。
func hide_close() -> void:
	_close_word.visible = false


func say(text: String, base_px := UiPalette.T_BODY, quiet := false) -> SandNote:
	var palette := SandPalette.today()
	var note := SandNote.new(text, px(base_px), palette.soft if quiet else palette.text, room())
	body.add_child(note)
	return note


## 左に見出し、右に選ぶ物を置いた1行。見出しは、右の物の1行目と高さをそろえる。
func pair(caption: String, broad: float, made: Control, into: Container = null) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 0)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var word := SandNote.new(caption, px(CAPTION_PX), SandPalette.today().soft, px(broad))
	word.line_box = SandChoice.row()
	for part: Control in [word, made]:
		part.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		row.add_child(part)
	(body if into == null else into).add_child(row)


## 語から1つを選ぶ並び。`broad` は使わない幅。
func words(labels: Array, now: int, broad: float, on_picked: Callable) -> SandChoice:
	var made := SandChoice.new(labels, now, px(UiPalette.T_BODY), room() - px(broad), unit)
	made.picked.connect(on_picked)
	return made


func gap(height: float) -> void:
	var space := Control.new()
	space.custom_minimum_size.y = px(height)
	space.mouse_filter = Control.MOUSE_FILTER_IGNORE
	body.add_child(space)


## 中身の背丈に板を合わせる。画面に収まらないぶんは中身だけを送る。
func fit() -> void:
	var screen := PortraitModal.screen_size()
	size = screen
	_dim.size = screen
	_dim.color = Color(SandPalette.today().plate_low, DIM_ALPHA)
	var head := _head()
	var foot := _foot_tall()
	body.custom_minimum_size.x = room()
	var needs := body.get_combined_minimum_size().y
	var tall := minf(needs, spare())
	_plate.size = Vector2(_plate_width(), head + tall + foot + BURIED * unit)
	_scroll.position = Vector2(_pad(), head)
	_scroll.size = Vector2(room(), tall)
	if needs > tall:
		_scroll.size.x += _pad() * 0.6
		SandScroll.dress(_scroll, unit, true)
	_place_head()
	_place_foot(head + tall + foot)
	_lay_sand()
	_face.repaint()
	_stand(_risen)


## 中身を送らずに置ける背丈の上限。`set_go()` と `set_side()` を済ませてから読む。
func spare() -> float:
	var top := PORTRAIT_TOP_MARGIN if portrait else TOP_MARGIN
	return _crest() - top - LIP * unit - _head() - _foot_tall()


func _head() -> int:
	return px(HEAD if not title.is_empty() else HEAD_BARE)


func _foot_tall() -> int:
	return px(FOOT) + px(FOOT_GAP) if _go.visible or not _sides.is_empty() else px(FOOT_BARE)


func _plate_width() -> float:
	var screen := PortraitModal.screen_size()
	return screen.x - PORTRAIT_SIDE * 2.0 if portrait else minf(wide, screen.x)


func _pad() -> float:
	return PAD_PORTRAIT * unit if portrait else PAD


func _place_head() -> void:
	var at := Vector2(_plate.size.x - _pad(), px(HEAD_BASE))
	var right := HORIZONTAL_ALIGNMENT_RIGHT
	for word: SandWord in [_close_word, _leave_sign]:
		word.place(at, px(CLOSE_PX), right, TOUCH * unit)


func _place_foot(line: float) -> void:
	var tall := px(FOOT)
	_foot.size = _plate.size
	if _go.visible:
		_go.title_px = px(GO_PX)
		_go.note_px = px(GO_NOTE_PX)
		_go.title_base = GO_BASE * unit
		_go.note_base = GO_NOTE_BASE * unit
		_go.tracking = GO_TRACKING * unit
		_go.slant = GO_SLANT * unit
		var said := SandText.title_width(_go.title, _go.title_px, _go.tracking)
		var broad := maxf(px(GO_MIN), said + px(GO_PAD) * 2.0)
		_go.position = Vector2(_plate.size.x - broad, line - tall)
		_go.size = Vector2(broad, _plate.size.y - _go.position.y)
		_go.text_height = tall
		_go.queue_redraw()
	var at := Vector2(_pad(), line - tall * 0.5 + px(SIDE_PX) * BASELINE)
	for word in _sides:
		word.place(at, px(SIDE_PX), HORIZONTAL_ALIGNMENT_LEFT, TOUCH * unit)
		at.x += word.size.x + px(SIDE_GAP)


func _paint_plate(shape: PaintedShape) -> void:
	var palette := SandPalette.today()
	var face := Rect2(Vector2.ZERO, _plate.size)
	SandSlab.draw_plank(shape.get_canvas_item(), face, palette, LIP * unit)
	if not title.is_empty():
		var at := Vector2(_pad(), px(HEAD_BASE))
		SandText.title(shape, title, at, _title_px(), palette.text, TITLE_TRACKING)


## 見出しの大きさ。「閉じる」に触れるほど長い見出しは、触れない大きさまで縮める。
func _title_px() -> int:
	var broad := room()
	if _close_word.visible:
		broad -= _close_word.size.x + px(TITLE_GAP)
	var fitted := px(TITLE_PX)
	while fitted > px(CLOSE_PX) and SandText.title_width(title, fitted, TITLE_TRACKING) > broad:
		fitted -= 1
	return fitted


## 板の足元の砂。どの窓も同じ1枚の絵を貼る。
func _lay_sand() -> void:
	var scene := _sand_scene()
	var pose: SandPose = load(SandLand.POSE_PATH % (POSE + (SandLand.PORTRAIT if portrait else "")))
	scene.show_pose(pose, SandPalette.today(), PortraitModal.screen_size())
	_drift.lay(scene.pictures()[1], pose.fronts.back())


static func _sand_scene() -> SandScene:
	if not is_instance_valid(_sand):
		_sand = SandScene.new()
		_sand.bare = true
		_sand.unseen = true
		_sand.visible = false
		(Engine.get_main_loop() as SceneTree).root.add_child.call_deferred(_sand)
	return _sand


func _crest() -> float:
	return PORTRAIT_CREST if portrait else CREST


func _stand(risen: float) -> void:
	stand(risen, risen, risen)


## 板の高さ・手前の砂の高さ・後ろの暗さを、別々に決める(どれも 0 = 閉じた姿、1 = 立った姿)。
func stand(risen: float, sand: float, night: float) -> void:
	_risen = risen
	_dim.modulate.a = night
	_plate.position = Vector2(
		roundf((size.x - _plate.size.x) * 0.5), _crest() - standing() + depth() * (1.0 - risen)
	)
	_drift.position.y = (
		(_sand_scene().pictures()[1] as TextureRect).position.y + SAND_RISE * unit * (1.0 - sand)
	)


# --- 板を引く手応え(`WindowPull`)が読むもの ---------------------------------------


## 砂の上に出ている板の背丈。
func standing() -> float:
	return _plate.size.y - BURIED * unit


## 立った板が、見えなくなるまで沈む長さ。
func depth() -> float:
	return size.y + LIP * unit - _crest() + standing()


## 離すと閉じる所まで来たかを見せる字。足元の「やめる」は、そこまで引くと砂に隠れているので使わない。
## 閉じさせない窓では null。
func leave_word() -> SandWord:
	if _leave == null and _close_word.visible:
		return _close_word
	return _leave_sign if _leave != null or can_leave() else null


## 離すと閉じるなら、押すと閉じる字を砂色にして太い線を引く。
func tell_leave(on: bool) -> void:
	var word := leave_word()
	if word != null:
		word.chosen = on
		word.modulate = SandPalette.today().accent if on else Color.WHITE
	_leave_sign.visible = on and word == _leave_sign


func _gone() -> void:
	visible = false
	_closing = false
	mouse_behavior_recursive = Control.MOUSE_BEHAVIOR_INHERITED
	closed.emit()


## 板が砂を割って出るときに、裾から砂が跳ねる。
func _blow() -> void:
	var palette := SandPalette.today()
	var colors := [palette.sand_hi, palette.sand_mid, palette.sand_low]
	var spray := SandGrains.spray(
		DUST, colors, Vector2(_plate.size.x * 0.5, 4.0), Vector2(0.0, DUST_SPEED * unit)
	)
	spray.spread = DUST_SPREAD * unit
	spray.life = DUST_LIFE
	_grains.burst(Vector2(size.x * 0.5, _crest() + 8.0), spray)


func _on_dim_input(event: InputEvent) -> void:
	var press := event as InputEventMouseButton
	if press != null and press.pressed and press.button_index == MOUSE_BUTTON_LEFT:
		dismiss()


func _stop() -> void:
	if _rise != null and _rise.is_valid():
		_rise.kill()
