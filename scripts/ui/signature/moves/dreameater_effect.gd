extends SignatureMove
## ドリームイーターの設置(GameDesign.md 9章):駒の頭上に藤色の三日月が昇り、相手の側から星を浮かべた夢の泡が
## ふわりと漂ってくると、三日月がその泡をかじり取り、泡が弾けて金の星屑が散る(静止。見るはずだった夢を食べてしまう)。

const RISE := 0.14
const DRIFT := 0.26
const BITE := 0.12
## 三日月の位置(駒の中心から)と半径、泡の半径と漂い始める距離・揺れ、星屑の数と飛ぶ距離。
const MOON := Vector2(-6.0, -78.0)
const MOON_R := 18.0
const BUBBLE := 11.0
const DISTANCE := 80.0
const SWAY := 10.0
const DUST := 8
const DUST_REACH := 26.0
const SEGMENTS := 14
const TOP := 104.0


func top_extent() -> float:
	return TOP * zoom


func impact_at() -> float:
	return RISE + DRIFT + BITE


func draw(item: CanvasItem, t: float) -> void:
	if targets.is_empty():
		return
	var ci := item.get_canvas_item()
	var alpha := fade_alpha(t) * minf(phase(t, 0.0, RISE) * 1.5, 1.0)
	var rise := ease(phase(t, 0.0, RISE), 0.5)
	var moon := from + (MOON + Vector2(0.0, 16.0 * (1.0 - rise))) * zoom
	var mouth := moon + Vector2(MOON_R * 0.55, 0.0) * zoom
	var start := (
		mouth + (PeekPaint.toward_foe(from, targets[0]) * DISTANCE + Vector2(30.0, 0.0)) * zoom
	)
	var drift := ease(phase(t, RISE, DRIFT), 0.7)
	var bite := phase(t, RISE + DRIFT, BITE)
	var chew := sin(bite * PI * 2.0) * 0.18
	_crescent(item, moon, MOON_R * zoom, -0.35 + chew, alpha)
	if drift > 0.0 and bite < 1.0:
		var at := start.lerp(mouth, drift) + Vector2(sin(drift * PI * 2.0) * SWAY * zoom, 0.0)
		var r := BUBBLE * zoom * (1.0 - bite * 0.7)
		ShapePaint.circle(ci, at, r + 1.6, Color(UiPalette.INK_950, alpha * 0.6))
		ShapePaint.circle(ci, at, r, Color(UiPalette.DREAM_MOON, alpha * 0.55))
		ShapePaint.circle(
			ci, at + Vector2(-r * 0.35, -r * 0.35), r * 0.25, Color(UiPalette.IVORY, alpha)
		)
		ShapePaint.circle(
			ci, at + Vector2(r * 0.2, r * 0.15), r * 0.18, Color(UiPalette.GOLD, alpha)
		)
	var burst := phase(t, impact_at(), FADE)
	if burst > 0.0 and burst < 1.0:
		for i in range(DUST):
			var dir := Vector2.from_angle(TAU * float(i) / float(DUST) + 0.3)
			var at := mouth + dir * DUST_REACH * zoom * ease(burst, 0.4)
			ShapePaint.circle(ci, at, 2.2 * zoom * (1.0 - burst), Color(UiPalette.GOLD, alpha))
	SignaturePaint.pulse_ring(item, mouth, burst, alpha)


## 藤色の三日月(右へ口を開く)。`tilt` で傾ける。
func _crescent(item: CanvasItem, center: Vector2, radius: float, tilt: float, alpha: float) -> void:
	if alpha <= 0.0:
		return
	var ci := item.get_canvas_item()
	var points := PackedVector2Array()
	for i in range(SEGMENTS + 1):
		var a := PI * 0.5 + PI * float(i) / float(SEGMENTS)
		points.append(center + Vector2(cos(a), sin(a)).rotated(tilt) * radius)
	for i in range(SEGMENTS, -1, -1):
		var a := PI * 0.5 + PI * float(i) / float(SEGMENTS)
		points.append(center + Vector2(cos(a) * 0.4, sin(a)).rotated(tilt) * radius)
	var rim := PackedVector2Array(points)
	rim.append(points[0])
	ShapePaint.colored_polygon(ci, points, Color(UiPalette.DREAM_MOON, alpha))
	ShapePaint.polyline(ci, rim, Color(UiPalette.INK_950, alpha), 2.0, true)
