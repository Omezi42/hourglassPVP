class_name MatchTurnEnd
extends Button
## 手番の板の右端の「ターン終了」(GameDesign.md 9章「対局画面の見た目」)。
## 自分の番は砂色の面に明朝の字。相手の番は同じ場所が板の色へ沈み、「相手の手番」と出る。
## 動かせるものが無くなると日が差す(`set_dawn()`)。光は1度描いた帯を横へ動かすだけで、面も字も描き直さない。

const OWN_LABEL := "ターン終了"
const FOE_LABEL := "相手の手番"
const TURN_SECONDS := 0.5
## 左辺の斜めの幅。
const SLANT := 24.0
const PRESS_SINK := 5.0
const HOVER_LIGHT := 0.12
const FOE_FONT := 0.8
const TRACKING := 1
## 日差し。面全体の明るみ・上の縁の照り・左から右へ渡る帯(半幅と濃さ。細い帯を重ねて縁をぼかす)。
const DAWN := Color(1.0, 0.98, 0.88)
const DAWN_FACE := 0.20
const DAWN_EDGE := 0.9
const DAWN_EDGE_WIDTH := 3.0
const DAWN_SECONDS := 0.45
const SWEEP_SECONDS := 2.4
## 帯が現れる・消えるまでの、渡る秒数に対する割合。
const SWEEP_FADE := 0.2
const SWEEP_HALF := 46.0
const SWEEP_LAYERS := 7
const SWEEP_THIN := 6.0
const SWEEP_ALPHA := 0.055

var label_font := 32

## 0=自分の番の砂色、1=相手の番の板の色。
var _away := 1.0
var _hover := 0.0
var _press := 0.0
var _turn_tween: Tween
var _hover_tween: Tween
var _press_tween: Tween
var _own_turn := false
var _dawn := false
var _dawn_tween: Tween
var _sweep_tween: Tween
## 日の当たる面と、渡る帯(面の内側だけを動き、両端では濃さで出入りする)。
var _lit := PaintedShape.new(_paint_lit)
var _sweep := PaintedShape.new(_paint_sweep)
## 字は光の手前に置く。
var _label := PaintedShape.new(_paint_label)


func _init() -> void:
	SandSlab.strip_styles(self)
	_lit.modulate.a = 0.0
	_lit.visible = false
	_lit.add_child(_sweep)
	add_child(_lit)
	add_child(_label)
	mouse_entered.connect(_aim_hover.bind(1.0))
	mouse_exited.connect(_aim_hover.bind(0.0))
	button_down.connect(_aim_press.bind(1.0))
	button_up.connect(_aim_press.bind(0.0))


## 手番が移ったら面の色を入れ替える。演出の途中で押せない間は色を変えない(押せないだけで、番は続いているため)。
func set_turn(own: bool, at_once := false) -> void:
	if own == _own_turn and not at_once:
		return
	_own_turn = own
	if _turn_tween != null and _turn_tween.is_valid():
		_turn_tween.kill()
	var goal := 0.0 if own else 1.0
	if at_once or not is_inside_tree():
		_set_away(goal)
		return
	_turn_tween = create_tween()
	_turn_tween.set_ease(Tween.EASE_IN_OUT).set_trans(Tween.TRANS_SINE)
	_turn_tween.tween_method(_set_away, _away, goal, TURN_SECONDS)


## 動かせるものが残っていないとき、面に日を差す。
func set_dawn(on: bool) -> void:
	if on == _dawn:
		return
	_dawn = on
	if _dawn_tween != null and _dawn_tween.is_valid():
		_dawn_tween.kill()
	if on:
		_lit.visible = true
		_start_sweep()
	_dawn_tween = create_tween()
	_dawn_tween.tween_property(_lit, "modulate:a", float(on), DAWN_SECONDS)
	if not on:
		_dawn_tween.tween_callback(_stop_sweep)


func _start_sweep() -> void:
	if _sweep_tween != null and _sweep_tween.is_valid():
		return
	_lit.repaint()
	_sweep.repaint()
	_sweep_tween = create_tween().set_loops()
	_sweep_tween.tween_method(_set_sweep, 0.0, 1.0, SWEEP_SECONDS)


func _set_sweep(k: float) -> void:
	_sweep.position.x = lerpf(SLANT + SWEEP_HALF, size.x - SWEEP_HALF, k)
	_sweep.modulate.a = minf(minf(k, 1.0 - k) / SWEEP_FADE, 1.0)


func _stop_sweep() -> void:
	_lit.visible = false
	if _sweep_tween != null and _sweep_tween.is_valid():
		_sweep_tween.kill()


func _aim_hover(target: float) -> void:
	if _hover_tween != null and _hover_tween.is_valid():
		_hover_tween.kill()
	if not is_inside_tree() or (disabled and target > 0.0):
		return
	_hover_tween = create_tween()
	_hover_tween.tween_method(_set_hover, _hover, target, UiPalette.DUR_HOVER)


func _aim_press(target: float) -> void:
	if _press_tween != null and _press_tween.is_valid():
		_press_tween.kill()
	if not is_inside_tree() or (disabled and target > 0.0):
		return
	_press_tween = create_tween()
	_press_tween.tween_method(_set_press, _press, target, UiPalette.DUR_PRESS)


func _set_away(value: float) -> void:
	_away = value
	queue_redraw()


func _set_hover(value: float) -> void:
	_hover = value
	queue_redraw()


func _set_press(value: float) -> void:
	_press = value
	queue_redraw()


func _draw() -> void:
	var palette := SandPalette.today()
	var sink := PRESS_SINK * _press
	var lit := HOVER_LIGHT * _hover * (1.0 - _press)
	var high := palette.sand_hi.lightened(lit).lerp(palette.plate_hi, _away)
	var low := palette.sand_low.lightened(lit).lerp(palette.plate_low, _away)
	var face := PackedVector2Array(
		[Vector2(SLANT, sink), Vector2(size.x, sink), size, Vector2(0.0, size.y)]
	)
	UiKit.vgrad(get_canvas_item(), face, [[0.0, high], [1.0, low]], true)
	_label.repaint()


func _paint_lit(shape: PaintedShape) -> void:
	var ci := shape.get_canvas_item()
	var face := PackedVector2Array(
		[Vector2(SLANT, 0.0), Vector2(size.x, 0.0), size, Vector2(0.0, size.y)]
	)
	UiKit.fill(ci, face, Color(DAWN, DAWN_FACE))
	var edge := Rect2(SLANT, 0.0, size.x - SLANT, DAWN_EDGE_WIDTH)
	shape.draw_rect(edge, Color(DAWN, DAWN_EDGE))


func _paint_sweep(shape: PaintedShape) -> void:
	for i in SWEEP_LAYERS:
		var half := SWEEP_HALF - i * SWEEP_THIN
		var band := PackedVector2Array(
			[
				Vector2(-half, 0.0),
				Vector2(half, 0.0),
				Vector2(half - SLANT, size.y),
				Vector2(-half - SLANT, size.y),
			]
		)
		UiKit.fill(shape.get_canvas_item(), band, Color(DAWN, SWEEP_ALPHA))


func _paint_label(shape: PaintedShape) -> void:
	var palette := SandPalette.today()
	var sink := PRESS_SINK * _press
	var text := FOE_LABEL if _away > 0.5 else OWN_LABEL
	# 入れ替わりの真ん中で字を消し、2つの字が重ならないようにする。
	var alpha := absf(_away - 0.5) * 2.0
	var font := UiFonts.display_font_for(text, TextGlyphs.ui_font())
	var px := int(label_font * (FOE_FONT if _away > 0.5 else 1.0))
	var width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	var tracked := TRACKING * (text.length() - 1)
	var at := Vector2(
		(size.x + SLANT * 0.5 - width - tracked) * 0.5,
		size.y * 0.46 + px * SandSlab.BASELINE + sink * 0.6
	)
	var color := palette.soft if _away > 0.5 else palette.ink
	for i in text.length():
		var glyph := text[i]
		shape.draw_string(
			font, at, glyph, HORIZONTAL_ALIGNMENT_LEFT, -1, px, Color(color, color.a * alpha)
		)
		at.x += font.get_string_size(glyph, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x + TRACKING
