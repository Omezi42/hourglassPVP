class_name MatchTurnEnd
extends Button
## 手番の板の右端の「ターン終了」(GameDesign.md 9章「対局画面の見た目」)。
## 自分の番は砂色の面に明朝の字。相手の番は同じ場所が板の色へ沈み、「相手の手番」と出る。

const OWN_LABEL := "ターン終了"
const FOE_LABEL := "相手の手番"
const TURN_SECONDS := 0.5
## 左辺の斜めの幅。
const SLANT := 24.0
const PRESS_SINK := 5.0
const HOVER_LIGHT := 0.12
const FOE_FONT := 0.8
const TRACKING := 1

var label_font := 32

## 0=自分の番の砂色、1=相手の番の板の色。
var _away := 1.0
var _hover := 0.0
var _press := 0.0
var _turn_tween: Tween
var _hover_tween: Tween
var _press_tween: Tween
var _own_turn := false


func _init() -> void:
	SandSlab.strip_styles(self)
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
		draw_string(
			font, at, glyph, HORIZONTAL_ALIGNMENT_LEFT, -1, px, Color(color, color.a * alpha)
		)
		at.x += font.get_string_size(glyph, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x + TRACKING
