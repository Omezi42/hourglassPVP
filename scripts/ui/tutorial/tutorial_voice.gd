class_name TutorialVoice
extends Control
## すなえると、その言葉(GameDesign.md 18章)。枠は持たず、空いている砂と空へ字を直に書く。
## 何を言うかは `CardMatchTutorial` が渡す。
##
## 誘導対局で相手が使うくぼみは左の2つだけなので、対局中は相手の砂丘の右側を使う。盤面は隠れない。

## 「つぎへ」か、言葉のあたりを押した。
signal next_pressed

## いる場所。引き直しの画面 / 対局中 / 結果の画面。
enum Place { MULLIGAN, BOARD, RESULT }

const NEXT := "つぎへ"
const STAGES := 5
const DOT_STEP := 0.95
const DOT_RADIUS := 0.24
const DOT_LEFT_ALPHA := 0.32
## 1字ずつ現れる速さと、場所を移る秒数。
const CHAR_SECONDS := 0.016
const MOVE_SECONDS := 0.5
const FADE_SECONDS := 0.2
const MIN_PX := 15
## 砂の目の上でも読めるように、字の後ろへ敷く影。
const SHADE := 5
const SHADE_ALPHA := 0.55
## 数字の丸と同じ色で書く語。
const STAT_WORDS: Array[String] = ["体力", "攻撃力"]

var figure := Sunaeru.new()
var text := ""

var _plan: Plan
var _portrait := false
var _place := Place.MULLIGAN
var _rows := PackedStringArray()
var _px := 20
var _shown := 0
var _letters := Control.new()
var _next := SandSlab.make(NEXT, Vector2.ZERO, UiPalette.T_BODY, SandSlab.Kind.BRIGHT)
var _dots := PaintedShape.new(_paint_dots)
var _stage := 0
var _touch := Control.new()
var _tracker := PressTracker.new()
var _tween: Tween
var _move: Tween


## 置き方。字の位置は画面の上の座標。
class Plan:
	extends RefCounted
	## すなえるの足元と、器の高さ。
	var foot := Vector2.ZERO
	var tall := 96.0
	## 字の左端・縦の中心・幅・収める高さ・大きさ・行送り(字の大きさに対する比)。
	var left := 0.0
	var middle := 0.0
	var room := 0.0
	var height := 0.0
	var px := 20
	var pitch := 1.5
	var next := Rect2()
	var next_px := 20
	## 進み具合の点の、左端の点。使わない場所では INF。
	var dots := Vector2.INF
	## 「つぎへ」が出ているあいだ押せる範囲。
	var area := Rect2()


static func plan_for(place: Place, portrait: bool) -> Plan:
	var plan := Plan.new()
	match place:
		Place.MULLIGAN:
			_plan_mulligan(plan, portrait)
		Place.BOARD:
			_plan_board(plan, portrait)
		Place.RESULT:
			_plan_result(plan, portrait)
	return plan


## 引き直しの画面では、見出しの代わりに話す。
static func _plan_mulligan(plan: Plan, portrait: bool) -> void:
	plan.foot = Vector2(84, 322) if portrait else Vector2(346, 254)
	plan.tall = 96.0 if portrait else 92.0
	plan.left = 154.0 if portrait else 414.0
	plan.middle = 270.0 if portrait else 200.0
	plan.room = 540.0 if portrait else 620.0
	plan.height = 116.0 if portrait else 108.0
	plan.px = 25 if portrait else 22
	plan.pitch = 1.38 if portrait else 1.5


static func _plan_board(plan: Plan, portrait: bool) -> void:
	if portrait:
		plan.foot = Vector2(318, 490)
		plan.tall = 100.0
		plan.left = 262.0
		plan.middle = 292.0
		plan.room = 446.0
		plan.height = 160.0
		plan.px = 25
		plan.pitch = 1.42
		plan.next = Rect2(506, 408, 198, 72)
		plan.next_px = 28
		plan.dots = Vector2(388, 446)
		plan.area = Rect2(254, 212, 458, 276)
		return
	plan.foot = Vector2(588, 284)
	plan.tall = 96.0
	plan.left = 656.0
	plan.middle = 162.0
	plan.room = 456.0
	plan.height = 132.0
	plan.px = 22
	plan.pitch = 1.46
	plan.next_px = 20
	plan.next = Rect2(966, 234, 140, 44)
	plan.dots = Vector2(664, 256)
	plan.area = Rect2(530, 98, 586, 188)


static func _plan_result(plan: Plan, portrait: bool) -> void:
	plan.foot = Vector2(196, 386) if portrait else Vector2(944, 466)
	plan.tall = 92.0 if portrait else 88.0
	plan.left = 262.0 if portrait else 1004.0
	plan.middle = 334.0 if portrait else 416.0
	plan.room = 420.0 if portrait else 266.0
	plan.height = 90.0
	plan.px = 27 if portrait else 20


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_letters.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_letters.draw.connect(_draw_letters)
	_touch.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_touch.gui_input.connect(_on_touch)
	_next.visible = false
	_next.pressed.connect(next_pressed.emit)
	add_child(figure)
	add_child(_letters)
	add_child(_dots)
	add_child(_touch)
	add_child(_next)


## 場所を替える。`at_once` でなければ、すなえるは飛んで移る。
func go(place: Place, portrait: bool, at_once := false) -> void:
	_place = place
	_portrait = portrait
	_plan = plan_for(place, portrait)
	figure.stand(_plan.tall)
	if _move != null and _move.is_valid():
		_move.kill()
	if at_once or not is_visible_in_tree():
		figure.position = _plan.foot
	else:
		_move = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		_move.tween_property(figure, "position", _plan.foot, MOVE_SECONDS)
	_next.size = _plan.next.size
	_next.position = _plan.next.position
	_next.font_size = _plan.next_px
	_touch.position = _plan.area.position
	_touch.size = _plan.area.size
	_dots.visible = _plan.dots != Vector2.INF
	_dots.position = _plan.dots if _dots.visible else Vector2.ZERO
	_dots.repaint()
	_lay_rows()


func place() -> Place:
	return _place


## 言う。`waits` のあいだは「つぎへ」を出す。
func say(line: String, waits: bool) -> void:
	_next.visible = waits
	_touch.mouse_filter = Control.MOUSE_FILTER_STOP if waits else Control.MOUSE_FILTER_IGNORE
	if line == text:
		return
	text = line
	_lay_rows()
	if _tween != null and _tween.is_valid():
		_tween.kill()
	var total := _length()
	if not is_visible_in_tree():
		_show_letters(total)
		return
	_show_letters(0)
	var seconds := total * CHAR_SECONDS
	figure.talk(seconds)
	_tween = create_tween()
	_tween.tween_method(_show_letters, 0, total, seconds)


## 何手番のうちどこまで来たか。
func set_stage(stage: int) -> void:
	if stage != _stage:
		_stage = stage
		_dots.repaint()


func _on_touch(event: InputEvent) -> void:
	if _tracker.feed(event, _touch.size) == PressTracker.Result.CONFIRMED:
		next_pressed.emit()


## 行に分ける。文字の大きさ「大」や長い文で幅か高さを越えるときは、収まるまで字を縮める。
func _lay_rows() -> void:
	if _plan == null:
		return
	_px = roundi(_plan.px * (1.0 if _portrait else TextSize.factor()))
	while true:
		_rows.clear()
		for line in text.split("\n", false):
			_rows.append_array(SandText.paragraph(line, _px, _plan.room))
		if _px <= MIN_PX or _fits():
			break
		_px -= 1
	_letters.queue_redraw()


func _fits() -> bool:
	for row in _rows:
		if SandText.width_of(row, _px) > _plan.room:
			return false
	return _rows.size() * _px * _plan.pitch <= _plan.height


func _length() -> int:
	var total := 0
	for row in _rows:
		total += row.length()
	return total


func _show_letters(count: int) -> void:
	if count != _shown:
		_shown = count
		_letters.queue_redraw()


func _draw_letters() -> void:
	if _plan == null:
		return
	var palette := SandPalette.today()
	var font := TextGlyphs.ui_font()
	var pitch := _px * _plan.pitch
	var at := Vector2(_plan.left, _plan.middle - (_rows.size() - 1) * pitch * 0.5)
	at.y += _px * SandSlab.BASELINE
	var shade := Color(palette.plate_low, SHADE_ALPHA)
	var left := _shown
	for row in _rows:
		var part := row.left(maxi(left, 0))
		_letters.draw_string_outline(
			font, at, part, HORIZONTAL_ALIGNMENT_LEFT, -1, _px, SHADE, shade
		)
		_write(part, at, palette.text)
		at.y += pitch
		left -= row.length()


## 1行を書く。「体力」と「攻撃力」だけは、盤面の数字の丸と同じ色にする。
func _write(part: String, at: Vector2, color: Color) -> void:
	var inks: Array[Color] = [SandPalette.health_ink, SandPalette.attack_ink]
	var rest := part
	while not rest.is_empty():
		var word := -1
		var cut := rest.length()
		for i in STAT_WORDS.size():
			var found := rest.find(STAT_WORDS[i])
			if found >= 0 and found < cut:
				word = i
				cut = found
		at.x += SandText.line(_letters, rest.left(cut), at, _px, color)
		if word < 0:
			return
		at.x += SandText.line(_letters, STAT_WORDS[word], at, _px, inks[word])
		rest = rest.substr(cut + STAT_WORDS[word].length())


## 準備+4手番の5つ。済んだ手番は満ち、いまの手番は輪で囲む。
func _paint_dots(shape: PaintedShape) -> void:
	if _plan == null:
		return
	var ci := shape.get_canvas_item()
	var accent := SandPalette.today().accent
	var radius := _plan.px * DOT_RADIUS
	for i in STAGES:
		var at := Vector2(_plan.px * DOT_STEP * i, 0.0)
		var done := i < _stage
		ShapePaint.circle(ci, at, radius, accent if done else Color(accent, DOT_LEFT_ALPHA))
		if i == _stage:
			ShapePaint.circle(ci, at, radius * 1.9, accent, false, 1.5, true)
