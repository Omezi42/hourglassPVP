extends SignatureMove
## チャームの設置(GameDesign.md 9章):駒の頭上に金で縁取った薔薇色の心が浮かんで脈打ち、心の先から紅い操り糸が
## 相手の駒へ弧を描いて伸び、駒に巻きついて締まると、相手の色の小旗が駒に立つ(反転。まだ何も知らない砂ほどよく懐く)。

const APPEAR := 0.12
const REACH := 0.26
const CINCH := 0.16
const RAISE := 0.16
## 心の中心(駒の中心から)と大きさ、脈打つ速さ、糸の弧の高さ。
const HEART := Vector2(0.0, -88.0)
const HEART_R := 14.0
const BEAT := 22.0
const ARC := 56.0
const TOP := 112.0


func top_extent() -> float:
	return TOP * zoom


func impact_at() -> float:
	return APPEAR + REACH + CINCH + RAISE


func draw(item: CanvasItem, t: float) -> void:
	if targets.is_empty():
		return
	var alpha := fade_alpha(t) * minf(phase(t, 0.0, APPEAR) * 1.5, 1.0)
	var target := targets[0]
	var center := from + HEART * zoom
	var rise := ease(phase(t, 0.0, APPEAR), 0.5)
	var beat := 1.0 + 0.12 * maxf(sin(t * BEAT), 0.0) * phase(t, APPEAR, REACH)
	var tip := center + Vector2(0.0, HEART_R * 1.2) * zoom
	var reach := ease(phase(t, APPEAR, REACH), 0.6)
	var lingering := alpha * (1.0 - phase(t, impact_at(), FADE))
	TurncoatPaint.cord(item, tip, target, ARC, reach, lingering)
	TurncoatPaint.noose(item, target, phase(t, APPEAR + REACH, CINCH), lingering)
	_heart(item, center + Vector2(0.0, 12.0 * (1.0 - rise)) * zoom, HEART_R * zoom * beat, alpha)
	TurncoatPaint.plant(item, target, phase(t, APPEAR + REACH + CINCH, RAISE), lingering, t)
	SignaturePaint.pulse_ring(item, target, phase(t, impact_at(), FADE), alpha)


## 二つの丸と下向きの三角で組んだ心。金の縁と照り。
func _heart(item: CanvasItem, at: Vector2, r: float, alpha: float) -> void:
	if alpha <= 0.0:
		return
	var ci := item.get_canvas_item()
	var lobe := Vector2(r * 0.55, -r * 0.15)
	var tri := PackedVector2Array(
		[
			at + Vector2(-r * 1.08, r * 0.05),
			at + Vector2(r * 1.08, r * 0.05),
			at + Vector2(0.0, r * 1.35)
		]
	)
	for k in range(2):
		var grow := 2.4 if k == 0 else 0.0
		var color := UiPalette.INK_950 if k == 0 else UiPalette.KINTSUGI
		ShapePaint.circle(ci, at + Vector2(-lobe.x, lobe.y), r * 0.62 + grow, Color(color, alpha))
		ShapePaint.circle(ci, at + lobe, r * 0.62 + grow, Color(color, alpha))
		ShapePaint.convex_polygon(ci, ForesightPaint.grown(tri, at, grow), Color(color, alpha))
	var inner := ForesightPaint.grown(tri, at, -2.4)
	ShapePaint.circle(
		ci, at + Vector2(-lobe.x, lobe.y), r * 0.62 - 2.2, Color(UiPalette.HEART_PINK, alpha)
	)
	ShapePaint.circle(ci, at + lobe, r * 0.62 - 2.2, Color(UiPalette.HEART_PINK, alpha))
	ShapePaint.convex_polygon(ci, inner, Color(UiPalette.HEART_PINK, alpha))
	ShapePaint.circle(
		ci, at + Vector2(-r * 0.62, -r * 0.35), r * 0.2, Color(UiPalette.IVORY, alpha * 0.8)
	)
