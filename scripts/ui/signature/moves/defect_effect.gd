extends SignatureMove
## ディフェクトの設置(GameDesign.md 9章):駒の頭上に金の風見が現れ、矢がくるりと回って行き過ぎてから相手の駒を指して止まり、
## 矢の先から紅い操り糸がまっすぐ飛んで駒に巻きつき、相手の色の小旗が立つ(反転。負けている側へ行くのは勇気か計算か)。

const APPEAR := 0.1
const TURN := 0.3
const SHOOT := 0.18
const CINCH := 0.14
const RAISE := 0.14
## 風見の心棒の上端(駒の中心から)・心棒の長さ、矢の半分の長さ、回り始めの向き(真上から)と回る量。
const VANE := Vector2(0.0, -92.0)
const SPINDLE := 30.0
const ARROW_HALF := 26.0
const TURN_FROM := PI
const TURNS := 1.0
const TOP := 112.0


func top_extent() -> float:
	return TOP * zoom


func impact_at() -> float:
	return APPEAR + TURN + SHOOT + CINCH + RAISE


func draw(item: CanvasItem, t: float) -> void:
	if targets.is_empty():
		return
	var alpha := fade_alpha(t) * minf(phase(t, 0.0, APPEAR) * 1.5, 1.0)
	var target := targets[0]
	var pivot := from + VANE * zoom
	var aim := (target - pivot).angle()
	var turn := back_out(phase(t, APPEAR, TURN))
	var angle := lerpf(aim + TURN_FROM + TAU * TURNS, aim, turn)
	var lingering := alpha * (1.0 - phase(t, impact_at(), FADE))
	var tip := pivot + Vector2.from_angle(angle) * ARROW_HALF * zoom
	var start := APPEAR + TURN
	TurncoatPaint.cord(item, tip, target, 8.0, ease(phase(t, start, SHOOT), 0.5), lingering)
	_vane(item, pivot, angle, alpha)
	TurncoatPaint.noose(item, target, phase(t, start + SHOOT, CINCH), lingering)
	TurncoatPaint.plant(item, target, phase(t, start + SHOOT + CINCH, RAISE), lingering, t)
	SignaturePaint.pulse_ring(item, target, phase(t, impact_at(), FADE), alpha)


## 心棒・四方の腕と、`angle` の向きの金の矢(矢じりと矢羽根)。矢の中心に雄鶏の代わりの金の玉。
func _vane(item: CanvasItem, pivot: Vector2, angle: float, alpha: float) -> void:
	if alpha <= 0.0:
		return
	var ci := item.get_canvas_item()
	var foot := pivot + Vector2(0.0, SPINDLE) * zoom
	item.draw_line(pivot, foot, Color(UiPalette.INK_950, alpha), 4.4 * zoom)
	item.draw_line(pivot, foot, Color(UiPalette.CAST_IRON, alpha), 2.4 * zoom)
	var arm := Vector2(16.0, 0.0) * zoom
	var arm_y := foot + Vector2(0.0, -SPINDLE * 0.35) * zoom
	item.draw_line(arm_y - arm, arm_y + arm, Color(UiPalette.INK_950, alpha), 4.0 * zoom)
	item.draw_line(arm_y - arm, arm_y + arm, Color(UiPalette.CAST_IRON, alpha), 2.2 * zoom)
	var axis := Vector2.from_angle(angle)
	var side := Vector2(-axis.y, axis.x)
	var half := ARROW_HALF * zoom
	var tail := pivot - axis * half
	var head := pivot + axis * half
	var shaft := PackedVector2Array([tail, head])
	ShapePaint.polyline(ci, shaft, Color(UiPalette.INK_950, alpha), 5.0 * zoom, true)
	ShapePaint.polyline(ci, shaft, Color(UiPalette.COIN_GOLD, alpha), 3.0 * zoom, true)
	var point := PackedVector2Array(
		[
			head + axis * 10.0 * zoom,
			head - axis * 2.0 * zoom + side * 6.0 * zoom,
			head - axis * 2.0 * zoom - side * 6.0 * zoom
		]
	)
	var fin := PackedVector2Array(
		[
			tail + axis * 4.0 * zoom,
			tail - axis * 4.0 * zoom + side * 7.0 * zoom,
			tail - axis * 10.0 * zoom,
			tail - axis * 4.0 * zoom - side * 7.0 * zoom
		]
	)
	for shape: PackedVector2Array in [point, fin]:
		var mid := shape[0].lerp(shape[2], 0.5)
		ShapePaint.convex_polygon(
			ci, ForesightPaint.grown(shape, mid, 1.8), Color(UiPalette.INK_950, alpha)
		)
		ShapePaint.convex_polygon(ci, shape, Color(UiPalette.COIN_GOLD, alpha))
	ShapePaint.circle(ci, pivot, 6.0 * zoom, Color(UiPalette.INK_950, alpha))
	ShapePaint.circle(ci, pivot, 4.4 * zoom, Color(UiPalette.KINTSUGI, alpha))
