class_name TurncoatPaint
extends RefCounted
## 寝返りの刻の演出(GameDesign.md 9章)の共通の部品。相手の駒へ伸びて巻きつく紅い操り糸と、
## 連れ去った駒に立つ相手の色の小旗(絵の天板の右端の旗と同じ)をコードで描く。
## `SignaturePaint` が行数の上限に近いため分けている。

const CORD := 2.6
const CORD_EDGE := 1.8
const STEPS := 20
## 締まる糸の輪の半径(締まりきった大きさ)と、締まり始めの倍率。
const LOOP := Vector2(30.0, 12.0)
const LOOP_OPEN := 1.8
const LOOP_SEGMENTS := 28
## 小旗の竿の高さ(駒の中心から)と旗の大きさ、はためく速さと振れ幅。
const POLE := 46.0
const FLAG := Vector2(22.0, 13.0)
const FLAG_WAVE := 14.0
const FLAG_SWAY := 2.0


## 操り糸。`a` から `b` への弧のうち `reach`(0→1)までを、濃い縁と紅の芯で描く。
static func cord(
	item: CanvasItem, a: Vector2, b: Vector2, lift: float, reach: float, alpha: float, size := 1.0
) -> void:
	if alpha <= 0.0 or reach <= 0.0:
		return
	var points := PackedVector2Array()
	for i in range(STEPS + 1):
		points.append(PourPaint.along(a, b, lift, reach * float(i) / float(STEPS)))
	var ci := item.get_canvas_item()
	ShapePaint.polyline(
		ci, points, Color(UiPalette.INK_950, alpha), (CORD + CORD_EDGE) * size, true
	)
	ShapePaint.polyline(ci, points, Color(UiPalette.TURN_CORD, alpha), CORD * size, true)


## 駒に巻きついて締まる糸の輪と結び目。`progress`(0→1)で広い輪から駒の胴まで締まる。
static func noose(
	item: CanvasItem, at: Vector2, progress: float, alpha: float, size := 1.0
) -> void:
	if alpha <= 0.0 or progress <= 0.0:
		return
	var radius := LOOP * lerpf(LOOP_OPEN, 1.0, ease(progress, 0.5)) * size
	var points := PackedVector2Array()
	for i in range(LOOP_SEGMENTS + 1):
		var a := TAU * float(i) / float(LOOP_SEGMENTS)
		points.append(at + Vector2(cos(a) * radius.x, sin(a) * radius.y))
	var ci := item.get_canvas_item()
	ShapePaint.polyline(
		ci, points, Color(UiPalette.INK_950, alpha), (CORD + CORD_EDGE) * size, true
	)
	ShapePaint.polyline(ci, points, Color(UiPalette.TURN_CORD, alpha), CORD * size, true)
	var knot := at + Vector2(radius.x * 0.7, radius.y * 0.7)
	ShapePaint.circle(ci, knot, 4.4 * size, Color(UiPalette.INK_950, alpha))
	ShapePaint.circle(ci, knot, 3.2 * size, Color(UiPalette.TURN_CORD, alpha))


## 連れ去った駒に立つ相手の色の小旗。`rise`(0→1)で竿が伸びて燕尾の旗が開く。`t` ではためく。
static func pennant(
	item: CanvasItem, foot: Vector2, rise: float, alpha: float, t: float, size := 1.0
) -> void:
	if alpha <= 0.0 or rise <= 0.0:
		return
	var ci := item.get_canvas_item()
	var top := foot + Vector2(0.0, -POLE * size * ease(rise, 0.5))
	item.draw_line(foot, top, Color(UiPalette.INK_950, alpha), 3.6 * size)
	item.draw_line(foot, top, Color(UiPalette.OAK, alpha), 2.0 * size)
	var open := clampf((rise - 0.35) / 0.65, 0.0, 1.0)
	if open > 0.0:
		var w := FLAG.x * size * ease(open, 0.5)
		var h := FLAG.y * size
		var sway := sin(t * FLAG_WAVE) * FLAG_SWAY * size
		var flag := PackedVector2Array(
			[
				top + Vector2(0.0, 2.0 * size),
				top + Vector2(w, 2.0 * size + sway),
				top + Vector2(w * 0.68, h * 0.5 + sway * 0.6),
				top + Vector2(w, h + sway),
				top + Vector2(0.0, h),
			]
		)
		var rim := PackedVector2Array()
		for p in flag:
			rim.append(p)
		rim.append(flag[0])
		ShapePaint.colored_polygon(ci, flag, Color(UiPalette.TURN_FLAG, alpha))
		var band_a := top + Vector2(w * 0.30, 2.0 * size + sway * 0.3)
		var band_b := top + Vector2(w * 0.18, h)
		item.draw_line(band_a, band_b, Color(UiPalette.IVORY, alpha * 0.9), 3.0 * size)
		ShapePaint.polyline(ci, rim, Color(UiPalette.INK_950, alpha), 1.6 * size, true)
	ShapePaint.circle(ci, top, 3.4 * size, Color(UiPalette.INK_950, alpha))
	ShapePaint.circle(ci, top, 2.4 * size, Color(UiPalette.KINTSUGI, alpha))


## 駒の右肩に小旗を立てる(連れ去る直前の印。着弾で駒が自分の場へ移るので、旗は着弾までに立ちきる)。
static func plant(
	item: CanvasItem, unit: Vector2, rise: float, alpha: float, t: float, size := 1.0
) -> void:
	pennant(item, unit + Vector2(16.0, -4.0) * size, rise, alpha, t, size)
