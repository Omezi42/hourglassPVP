extends SignatureMove
## ポートレイトの余砂(GameDesign.md 9章):砕けた駒の上に金の額縁が現れ、深い緑の画布を筆が左から右へ走って
## 生成りの胸像が描き上がると、額が空き枠へ降りて金色の輪が広がる(恵与。描かれた者より絵のほうが長く残る)。

const APPEAR := 0.14
const PAINT := 0.34
const DROP := 0.2
## 額の中心(駒の中心から)と半分の大きさ、縁の太さ、空き枠へ降りたときの縮み。
const FRAME := Vector2(0.0, -70.0)
const HALF := Vector2(24.0, 18.0)
## 実演の大きさでも胸像が読めるよう、額の中身ごと広げる倍率。
const GROW := 1.3
const BORDER := 4.0
const LANDED := 0.7
const TOP := 100.0


func top_extent() -> float:
	return TOP * zoom


func impact_at() -> float:
	return APPEAR + PAINT + DROP


func draw(item: CanvasItem, t: float) -> void:
	if targets.is_empty():
		return
	var alpha := fade_alpha(t) * minf(phase(t, 0.0, APPEAR) * 1.5, 1.0)
	var drop := ease(phase(t, APPEAR + PAINT, DROP), 1.6)
	var center := (from + FRAME * zoom).lerp(targets[0], drop)
	var size := lerpf(zoom * ease(phase(t, 0.0, APPEAR), 0.5), LANDED, drop)
	_portrait(item, center, size * GROW, phase(t, APPEAR, PAINT), alpha)
	SignaturePaint.boon_ring(item, targets[0], phase(t, impact_at(), FADE), alpha)


## 金の額縁と画布。`painted`(0→1)まで胸像が描き上がり、その先端に筆の穂先が光る。
func _portrait(
	item: CanvasItem, center: Vector2, size: float, painted: float, alpha: float
) -> void:
	if alpha <= 0.0 or size <= 0.0:
		return
	var ci := item.get_canvas_item()
	var half := HALF * size
	var outer := Rect2(center - half, half * 2.0)
	var inner := outer.grow(-BORDER * size)
	item.draw_rect(outer.grow(1.6), Color(UiPalette.INK_950, alpha))
	item.draw_rect(outer, Color(UiPalette.KINTSUGI, alpha))
	item.draw_rect(inner, Color(UiPalette.CANVAS_GREEN, alpha))
	var bust := inner.get_center() + Vector2(-2.0, 0.0) * size
	var sitter := Color(UiPalette.IVORY, alpha)
	ShapePaint.circle(ci, bust + Vector2(0.0, -4.0) * size, 5.4 * size, sitter)
	ShapePaint.convex_polygon(
		ci, MirrorPaint.ellipse(bust + Vector2(-1.0, 9.0) * size, Vector2(11.0, 6.0) * size), sitter
	)
	var edge := lerpf(inner.position.x, inner.end.x, painted)
	if painted < 1.0:
		var veil := Rect2(
			Vector2(edge, inner.position.y), Vector2(inner.end.x - edge, inner.size.y)
		)
		item.draw_rect(veil, Color(UiPalette.CANVAS_GREEN, alpha))
	item.draw_rect(inner, Color(UiPalette.INK_950, alpha * 0.6), false, 1.2)
	if painted > 0.0 and painted < 1.0:
		var tip := Vector2(edge, inner.get_center().y + sin(painted * 18.0) * inner.size.y * 0.3)
		ShapePaint.circle(ci, tip, 2.6 * size, Color(UiPalette.IVORY, alpha))
	for k in range(4):
		var corner := Vector2(
			outer.position.x if k % 2 == 0 else outer.end.x,
			outer.position.y if k < 2 else outer.end.y
		)
		ShapePaint.circle(ci, corner, 3.4 * size, Color(UiPalette.INK_950, alpha))
		ShapePaint.circle(ci, corner, 2.4 * size, Color(UiPalette.KINTSUGI, alpha))
