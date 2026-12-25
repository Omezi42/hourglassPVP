class_name CardAllyLink
extends Control
## 選んだ駒から、次に選ぶ駒へ引く砂粒の弧(2段の対象選択と、ターン終了の前の対象選択。GameDesign.md 9章)。
## 盤面の駒より手前へ出すため独立したオーバーレイとして持つ(`CardFlipBeam` と同じ理由)。

const ARC_BULGE := 70.0
## 同じ列の2体を結ぶときの、上への膨らみと、端を足元から上げる高さ(足元の数字と予測の丸に粒をかぶせない)。
const ROW_BULGE := 120.0
const ROW_LIFT := 54.0
const GRAIN_COUNT := 18
const GRAIN_MIN := 2.2
const GRAIN_GROW := 1.6
const GRAIN_OUTLINE := 1.2
const HEAD_BACK := 14.0
const HEAD_LENGTH := 12.0
const HEAD_HALF := 8.0
const HEAD_OUTLINE := 1.5

var _from: CardView
var _to: CardView


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	anchor_right = 1.0
	anchor_bottom = 1.0


func show_link(from: CardView, to: CardView) -> void:
	_from = from
	_to = to
	queue_redraw()


func clear() -> void:
	if _from == null:
		return
	_from = null
	_to = null
	queue_redraw()


func _draw() -> void:
	if _from == null or _to == null or not is_instance_valid(_from) or not is_instance_valid(_to):
		return
	var k := _xf(_to).get_scale().x
	var a := _pedestal_at(_from)
	var b := _pedestal_at(_to)
	var bulge := Vector2.RIGHT * ARC_BULGE
	if absf(b.x - a.x) > absf(b.y - a.y):
		bulge = Vector2.UP * ROW_BULGE
		a += Vector2.UP * ROW_LIFT * k
		b += Vector2.UP * ROW_LIFT * k
	var mid := (a + b) * 0.5 + bulge * k
	var pts := PackedVector2Array()
	for i in range(GRAIN_COUNT + 1):
		var t := float(i) / GRAIN_COUNT
		pts.append(a.lerp(mid, t).lerp(mid.lerp(b, t), t))
	var ci := get_canvas_item()
	var palette := SandPalette.today()
	for i in range(1, GRAIN_COUNT):
		var radius := (GRAIN_MIN + GRAIN_GROW * float(i) / GRAIN_COUNT) * k
		ShapePaint.circle(ci, pts[i], radius + GRAIN_OUTLINE * k, palette.plate_low)
		ShapePaint.circle(ci, pts[i], radius, palette.sand_hi)
	var dir := (pts[GRAIN_COUNT] - pts[GRAIN_COUNT - 1]).normalized()
	var tip := pts[GRAIN_COUNT] - dir * HEAD_BACK * k
	var side := dir.orthogonal() * HEAD_HALF * k
	var head := PackedVector2Array([tip + dir * HEAD_LENGTH * k, tip + side, tip - side])
	ShapePaint.colored_polygon(ci, head, palette.sand_hi)
	head.append(head[0])
	ShapePaint.polyline(ci, head, palette.plate_low, HEAD_OUTLINE * k, true)


func _xf(view: Control) -> Transform2D:
	return (
		get_global_transform_with_canvas().affine_inverse()
		* view.get_global_transform_with_canvas()
	)


func _pedestal_at(view: CardView) -> Vector2:
	return _xf(view) * Vector2(view.size.x * 0.5, CardView.FOOT_Y)
