class_name MatchFlipMark
extends Button
## 手番の板の反転権(GameDesign.md 9章「対局画面の見た目」)。両者の残りの粒を並べ、押すと使う駒を選ぶ。
## 使った粒は暗い穴になり、はじめの回数も数えられる。

const LABEL := "反転権"
const SIDES: Array[String] = ["自分", "相手"]
const DOT_GAP := 2.8
const DOT_HOLE := 1.4
const DISABLED_ALPHA := 0.55
## 選んでいる最中の下線の太さと、字の足元からの下がり(字の大きさに対する比)。
const LINE := 3.0
const LINE_DROP := 0.24
const CENTER := 0.46
## 縦の「反転権」の段と粒の段の高さ。下線が粒の段の字に掛からないだけ離す。
const STACK_LABEL := 0.34
const STACK_ROW := 0.66

## 使う駒を選んでいる最中か。下に水色の線を引く。
var armed := false:
	set(value):
		if armed != value:
			armed = value
			queue_redraw()
## 縦では「反転権」の下の段へ粒を置く。
var stacked := false
var label_font := 19
var side_font := 14
var dot_radius := 6.0
## 左端のあき。
var inset := 0.0

var _left: Array[int] = [0, 0]
var _total: Array[int] = [0, 0]
var _lit := 0.0
var _tween: Tween


func _init() -> void:
	SandSlab.strip_styles(self)
	mouse_entered.connect(_aim.bind(1.0))
	mouse_exited.connect(_aim.bind(0.0))


func set_counts(own_left: int, own_total: int, foe_left: int, foe_total: int) -> void:
	var left: Array[int] = [own_left, foe_left]
	var total: Array[int] = [maxi(own_total, own_left), maxi(foe_total, foe_left)]
	if left == _left and total == _total:
		return
	_left = left
	_total = total
	queue_redraw()


## 選んでいる最中の下線(自分の中の位置)。
func line_rect() -> Rect2:
	var font := TextGlyphs.ui_font()
	var width := font.get_string_size(LABEL, HORIZONTAL_ALIGNMENT_LEFT, -1, label_font).x
	return Rect2(inset, _label_y() + label_font * LINE_DROP, width, LINE)


## 粒の列の矩形(自分の中の位置)。
func dots_rect() -> Rect2:
	var center := _row_y()
	var start := _groups_left()
	var width := _group_width(0) + _group_gap() + _group_width(1)
	return Rect2(start, center - dot_radius * 2.0, width, dot_radius * 4.0)


func _aim(target: float) -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()
	if not is_inside_tree() or (disabled and target > 0.0):
		return
	_tween = create_tween()
	_tween.tween_method(_set_lit, _lit, target, UiPalette.DUR_HOVER)


func _set_lit(value: float) -> void:
	_lit = value
	queue_redraw()


func _row_y() -> float:
	return size.y * (STACK_ROW if stacked else CENTER)


func _label_y() -> float:
	return size.y * (STACK_LABEL if stacked else CENTER) + label_font * SandSlab.BASELINE


func _groups_left() -> float:
	if stacked:
		return inset
	var font := TextGlyphs.ui_font()
	var width := font.get_string_size(LABEL, HORIZONTAL_ALIGNMENT_LEFT, -1, label_font).x
	return inset + width + label_font * 1.4


func _group_gap() -> float:
	return dot_radius * (2.6 if stacked else 4.0)


func _group_width(side: int) -> float:
	var font := TextGlyphs.ui_font()
	var width := font.get_string_size(SIDES[side], HORIZONTAL_ALIGNMENT_LEFT, -1, side_font).x
	return width + dot_radius * (1.0 + DOT_GAP * _total[side])


func _draw() -> void:
	var palette := SandPalette.today()
	var font := TextGlyphs.ui_font()
	var fade := DISABLED_ALPHA if disabled else 1.0
	var bright := palette.text.lerp(palette.accent, _lit if not disabled else 0.0)
	draw_string(
		font,
		Vector2(inset, _label_y()),
		LABEL,
		HORIZONTAL_ALIGNMENT_LEFT,
		-1,
		label_font,
		SandPalette.select if armed else Color(bright, fade)
	)
	var x := _groups_left()
	for side in SIDES.size():
		_draw_group(Vector2(x, _row_y()), side, palette, font)
		x += _group_width(side) + _group_gap()
	if armed:
		draw_rect(line_rect(), SandPalette.select)


func _draw_group(at: Vector2, side: int, palette: SandPalette, font: Font) -> void:
	draw_string(
		font,
		at + Vector2(0.0, side_font * SandSlab.BASELINE),
		SIDES[side],
		HORIZONTAL_ALIGNMENT_LEFT,
		-1,
		side_font,
		palette.soft
	)
	var width := font.get_string_size(SIDES[side], HORIZONTAL_ALIGNMENT_LEFT, -1, side_font).x
	var ci := get_canvas_item()
	for i in _total[side]:
		var dot := at + Vector2(width + dot_radius * (2.4 + DOT_GAP * i), 0.0)
		if i < _left[side]:
			UiKit.fill(ci, UiKit.ellipse(dot, Vector2.ONE * dot_radius), palette.accent)
			continue
		UiKit.fill(ci, UiKit.ellipse(dot, Vector2.ONE * dot_radius), palette.plate_low)
		UiKit.stroke(
			ci, UiKit.ellipse(dot, Vector2.ONE * dot_radius), Color(palette.soft, 0.45), DOT_HOLE
		)
