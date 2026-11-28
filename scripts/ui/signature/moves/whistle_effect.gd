extends SignatureMove
## ホイッスルの設置(GameDesign.md 9章):駒の頭上にニッケルの呼び子が現れて吹き口を相手へ傾け、音の輪が3つ続けて
## 相手の駒へ飛ぶ。最後の輪が届くと火花が散る(打撃。笛の音を聞くと砂は急いで落ちる)。

const APPEAR := 0.12
const BLOW := 0.32
const RING_LAG := 0.08
const RINGS := 3
## 呼び子の中心(駒の中心から)・胴の半径・吹き口の半寸法、音の輪の大きさと開き。
const WHISTLE := Vector2(0.0, -86.0)
const BARREL_R := 15.0
const MOUTH_HALF := Vector2(18.0, 7.0)
const WAVE_R := 12.0
const WAVE_GROW := 1.2
const WAVE_SPREAD := 0.9
const TOP := 110.0


func top_extent() -> float:
	return TOP * zoom


func impact_at() -> float:
	return APPEAR + BLOW + RING_LAG * float(RINGS - 1)


func draw(item: CanvasItem, t: float) -> void:
	if targets.is_empty():
		return
	var alpha := fade_alpha(t) * minf(phase(t, 0.0, APPEAR) * 1.5, 1.0)
	var target := targets[0]
	var center := from + WHISTLE * zoom
	var aim := (target - center).normalized()
	var blowing := phase(t, APPEAR, BLOW + RING_LAG * float(RINGS - 1))
	var shiver := sin(blowing * PI * 10.0) * 0.04 * (1.0 - blowing)
	var mouth := _whistle(
		item, center, aim.angle() + PI + shiver, alpha * (1.0 - phase(t, impact_at(), FADE))
	)
	for k in range(RINGS):
		var s := phase(t, APPEAR + RING_LAG * float(k), BLOW)
		if s <= 0.0 or s >= 1.0:
			continue
		var at := mouth.lerp(target, ease(s, 0.8))
		var radius := WAVE_R * (1.0 + WAVE_GROW * s) * zoom
		var angle := aim.angle()
		var ci := item.get_canvas_item()
		ShapePaint.arc(
			ci,
			at - aim * radius,
			radius,
			angle - WAVE_SPREAD,
			angle + WAVE_SPREAD,
			14,
			Color(UiPalette.INK_950, alpha * 0.8),
			4.4,
			true
		)
		ShapePaint.arc(
			ci,
			at - aim * radius,
			radius,
			angle - WAVE_SPREAD,
			angle + WAVE_SPREAD,
			14,
			Color(UiPalette.STEEL, alpha),
			2.4,
			true
		)
	SignaturePaint.sparks(item, target, phase(t, impact_at(), FADE), alpha)


## 呼び子。丸い胴と、`facing` の向きへ伸びる角の吹き口、胴の穴。吹き口の先端(音の出口は胴の穴)を返す。
func _whistle(item: CanvasItem, center: Vector2, facing: float, alpha: float) -> Vector2:
	if alpha <= 0.0:
		return center
	var ci := item.get_canvas_item()
	var axis := Vector2.from_angle(facing)
	var side := Vector2(-axis.y, axis.x)
	var barrel := BARREL_R * zoom
	var mouth_c := center + axis * (barrel * 0.4 + MOUTH_HALF.x * zoom) - side * barrel * 0.45
	var hx := axis * MOUTH_HALF.x * zoom
	var hy := side * MOUTH_HALF.y * zoom
	var mouth := PackedVector2Array(
		[mouth_c - hx - hy, mouth_c + hx - hy, mouth_c + hx + hy, mouth_c - hx + hy]
	)
	ShapePaint.convex_polygon(
		ci, ForesightPaint.grown(mouth, mouth_c, 2.0), Color(UiPalette.INK_950, alpha)
	)
	ShapePaint.circle(ci, center, barrel + 2.0, Color(UiPalette.INK_950, alpha))
	ShapePaint.convex_polygon(ci, mouth, Color(UiPalette.STEEL, alpha))
	ShapePaint.circle(ci, center, barrel, Color(UiPalette.STEEL, alpha))
	ShapePaint.circle(ci, center, barrel * 0.42, Color(UiPalette.INK_950, alpha))
	ShapePaint.circle(
		ci, center + Vector2(1.5, 1.5) * zoom, barrel * 0.22, Color(UiPalette.FUSE_HEMP, alpha)
	)
	ShapePaint.circle(
		ci, center + Vector2(-4.0, -5.0) * zoom, barrel * 0.18, Color(UiPalette.IVORY, alpha * 0.8)
	)
	return center - axis * barrel * 0.2
