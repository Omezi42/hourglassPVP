extends SignatureMove
## タイムロックの砂術(GameDesign.md 9章):相手の駒たちの頭上に文字盤を嵌めた大きな真鍮の錠前が現れ、文字盤の針が
## くるりと一周して弦ががちゃんと閉まると、錠前から鉄の鎖が相手の駒それぞれへ伸びて巻きつく(払拭。錠の掛かった刻は誰にも回せない)。

const APPEAR := 0.14
const DIAL := 0.22
const BIND := 0.24
## 錠前の位置(相手の駒たちの中心から撃った位置への寄り)と大きさ、文字盤の半径、鎖の弧の高さ。
const LOCK_LEAN := 0.4
const LOCK_SIZE := 2.4
const FACE := 9.0
const ARC := -10.0


func impact_at() -> float:
	return APPEAR + DIAL + BIND


func draw(item: CanvasItem, t: float) -> void:
	if targets.is_empty():
		return
	var alpha := fade_alpha(t) * minf(phase(t, 0.0, APPEAR) * 1.6, 1.0)
	var hub := Vector2.ZERO
	for target in targets:
		hub += target
	var lock := (hub / float(targets.size())).lerp(from, LOCK_LEAN)
	var bind := ease(phase(t, APPEAR + DIAL, BIND), 0.6)
	for target in targets:
		SealPaint.chain(item, lock, target, ARC, bind, alpha * 0.95)
		SealPaint.wrap(item, target, phase(t, APPEAR + DIAL + BIND * 0.6, BIND * 0.4), alpha)
	var shut := phase(t, APPEAR + DIAL * 0.8, BIND * 0.3)
	SealPaint.padlock(item, lock, shut, alpha, LOCK_SIZE)
	var ci := item.get_canvas_item()
	var face := lock + Vector2(0.0, 1.5) * LOCK_SIZE
	ShapePaint.circle(ci, face, FACE + 1.6, Color(UiPalette.INK_950, alpha))
	ShapePaint.circle(ci, face, FACE, Color(UiPalette.IVORY, alpha))
	var hand := -PI * 0.5 + TAU * ease(phase(t, APPEAR, DIAL), 0.6)
	item.draw_line(
		face, face + Vector2.from_angle(hand) * FACE * 0.8, Color(UiPalette.INK_950, alpha), 2.0
	)
	for target in targets:
		SignaturePaint.drain_ring(item, target, phase(t, impact_at(), FADE), alpha)
