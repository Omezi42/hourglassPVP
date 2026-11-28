extends SignatureMove
## ドッペルの常在(GameDesign.md 9章):駒の頭上に金の縁の楕円の鏡が現れ、鏡面を照りがよぎると中に銀の横顔の
## 胸像が浮かび、胸像が鏡から抜け出して空き枠へ弧を描いて飛び、金色の輪が広がる(恵与。振り向くと自分が先に立っていた)。

const APPEAR := 0.14
const REFLECT := 0.24
const STEP := 0.3
## 鏡の中心(駒の中心から)と半径、胸像の大きさ(頭の半径)、飛ぶ弧の高さ。
const MIRROR := Vector2(0.0, -82.0)
const PANE := Vector2(22.0, 30.0)
const HEAD := 8.0
const ARC := 44.0
const TOP := 122.0


func top_extent() -> float:
	return TOP * zoom


func impact_at() -> float:
	return APPEAR + REFLECT + STEP


func draw(item: CanvasItem, t: float) -> void:
	if targets.is_empty():
		return
	var alpha := fade_alpha(t) * minf(phase(t, 0.0, APPEAR) * 1.5, 1.0)
	var center := from + MIRROR * zoom
	var size := zoom * ease(phase(t, 0.0, APPEAR), 0.5)
	MirrorPaint.pane(
		item,
		center,
		PANE * size,
		alpha * (1.0 - phase(t, impact_at(), FADE)),
		phase(t, APPEAR, REFLECT),
		0.0,
		UiPalette.KINTSUGI
	)
	var reflect := phase(t, APPEAR + REFLECT * 0.4, REFLECT * 0.6)
	var step := ease(phase(t, APPEAR + REFLECT, STEP), 0.8)
	var at := PourPaint.along(center + Vector2(0.0, 4.0) * size, targets[0], ARC, step)
	_bust(item, at, lerpf(size, 1.2, step), alpha * reflect)
	SignaturePaint.boon_ring(item, targets[0], phase(t, impact_at(), FADE), alpha)


## 右を向いた銀の横顔の胸像。`at` は胸の中心。
func _bust(item: CanvasItem, at: Vector2, size: float, alpha: float) -> void:
	if alpha <= 0.0 or size <= 0.0:
		return
	var ci := item.get_canvas_item()
	var head := at + Vector2(0.0, -HEAD * 1.2) * size
	var nose := head + Vector2(HEAD * 1.0, HEAD * 0.1) * size
	var chest := PackedVector2Array()
	for i in range(13):
		var a := PI + PI * float(i) / 12.0
		chest.append(at + Vector2(cos(a) * HEAD * 1.9, sin(a) * HEAD * 1.1 + HEAD * 0.9) * size)
	ShapePaint.convex_polygon(
		ci, ForesightPaint.grown(chest, at, 1.6), Color(UiPalette.INK_950, alpha)
	)
	ShapePaint.circle(ci, head, (HEAD + 1.6) * size, Color(UiPalette.INK_950, alpha))
	ShapePaint.circle(ci, nose, HEAD * 0.35 * size + 1.6, Color(UiPalette.INK_950, alpha))
	ShapePaint.convex_polygon(ci, chest, Color(UiPalette.MIRROR_RIM, alpha))
	ShapePaint.circle(ci, head, HEAD * size, Color(UiPalette.MIRROR_RIM, alpha))
	ShapePaint.circle(ci, nose, HEAD * 0.35 * size, Color(UiPalette.MIRROR_RIM, alpha))
	item.draw_line(
		head + Vector2(-HEAD * 0.6, -HEAD * 0.3) * size,
		head + Vector2(-HEAD * 0.1, -HEAD * 0.7) * size,
		Color(UiPalette.IVORY, alpha),
		1.6
	)
