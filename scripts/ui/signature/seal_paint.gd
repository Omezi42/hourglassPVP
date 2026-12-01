class_name SealPaint
extends RefCounted
## 封じの刻の演出(GameDesign.md 9章)の共通の部品。絵の板を横切る鉄の鎖と真鍮の錠前(対局画面の台座の鎖・檻の印と
## 同じ言葉)をコードで描く。`SignaturePaint` が行数の上限に近いため分けている。

## 鎖の環1つの長さと、正面の環の半分の大きさ・横向きの環の太さ、縁の太さ。
const LINK_STEP := 11.0
const LINK_FACE := Vector2(7.0, 4.2)
const LINK_EDGE := 3.0
const WIRE := 2.2
const EDGE := 1.6
const LINK_SEGMENTS := 14
## 錠前の胴の半分の大きさ、弦(つる)の半径、弦が開いたときの持ち上がり。
const LOCK_BODY := Vector2(9.0, 7.5)
const SHACKLE := 6.0
const SHACKLE_OPEN := 7.0
const CORNER_SEGMENTS := 3
## 巻きつく鎖の輪の半径(締まりきった大きさ)と、締まり始めの倍率。
const WRAP := Vector2(30.0, 12.0)
const WRAP_OPEN := 1.7


## 鉄の鎖。`a` から `b` への弧(`lift` で持ち上げる)の `reach`(0→1)までに、正面の環と横向きの環を交互に並べる。
static func chain(
	item: CanvasItem, a: Vector2, b: Vector2, lift: float, reach: float, alpha: float, size := 1.0
) -> void:
	if alpha <= 0.0 or reach <= 0.0:
		return
	var length := a.distance_to(b) + absf(lift)
	var count := maxi(int(length * reach / (LINK_STEP * size)), 1)
	for i in range(count):
		var s := reach * (float(i) + 0.5) / float(count)
		var at := PourPaint.along(a, b, lift, s)
		var ahead := PourPaint.along(a, b, lift, minf(s + 0.02, 1.0))
		var tilt := (ahead - at).angle() if ahead != at else (b - a).angle()
		link(item, at, tilt, i % 2 == 0, alpha, size)


## 鎖の環1つ。`face` が真なら正面を向いた楕円の環、偽なら横を向いた細い環。
static func link(
	item: CanvasItem, at: Vector2, tilt: float, face: bool, alpha: float, size := 1.0
) -> void:
	var ci := item.get_canvas_item()
	var half := LINK_FACE * size if face else Vector2(LINK_FACE.x * size, LINK_EDGE * size * 0.5)
	var ring := MirrorPaint.ellipse(at, half, tilt, LINK_SEGMENTS)
	ring.append(ring[0])
	if face:
		ShapePaint.polyline(ci, ring, Color(UiPalette.INK_950, alpha), (WIRE + EDGE) * size, true)
		ShapePaint.polyline(ci, ring, Color(UiPalette.SEAL_IRON, alpha), WIRE * size, true)
		return
	ShapePaint.convex_polygon(
		ci,
		MirrorPaint.ellipse(at, half + Vector2.ONE * EDGE * size, tilt, LINK_SEGMENTS),
		Color(UiPalette.INK_950, alpha)
	)
	ShapePaint.convex_polygon(ci, ring, Color(UiPalette.SEAL_IRON, alpha))


## 真鍮の錠前。`shut`(0→1)で持ち上がった弦が下りて閉まる。
static func padlock(
	item: CanvasItem, center: Vector2, shut: float, alpha: float, size := 1.0
) -> void:
	if alpha <= 0.0:
		return
	var ci := item.get_canvas_item()
	var body := LOCK_BODY * size
	var lift := SHACKLE_OPEN * size * (1.0 - ease(clampf(shut, 0.0, 1.0), 0.4))
	var hub := center - Vector2(0.0, body.y + lift * 0.5)
	var bow := PackedVector2Array()
	for i in range(LINK_SEGMENTS + 1):
		var a := PI + PI * float(i) / float(LINK_SEGMENTS)
		bow.append(hub + Vector2(cos(a), sin(a)) * SHACKLE * size)
	bow.insert(0, bow[0] + Vector2(0.0, body.y * 0.6 + lift))
	bow.append(bow[bow.size() - 1] + Vector2(0.0, body.y * 0.6 + lift * 0.0))
	ShapePaint.polyline(ci, bow, Color(UiPalette.INK_950, alpha), (WIRE + 1.4 + EDGE) * size, true)
	ShapePaint.polyline(ci, bow, Color(UiPalette.SEAL_IRON, alpha), (WIRE + 1.4) * size, true)
	var rect := Rect2(center - body, body * 2.0)
	var edge := Vector2.ONE * EDGE * size
	ShapePaint.convex_polygon(
		ci,
		UiPaint.rounded_rect_points_uniform(rect.grow(EDGE * size), 3.0 * size, CORNER_SEGMENTS),
		Color(UiPalette.INK_950, alpha)
	)
	ShapePaint.convex_polygon(
		ci,
		UiPaint.rounded_rect_points_uniform(rect, 2.6 * size, CORNER_SEGMENTS),
		Color(UiPalette.SEAL_BRASS, alpha)
	)
	ShapePaint.convex_polygon(
		ci,
		UiPaint.rounded_rect_points_uniform(
			Rect2(rect.position + edge, Vector2(rect.size.x - edge.x * 2.0, size * 2.4)),
			size,
			CORNER_SEGMENTS
		),
		Color(UiPalette.GOLD_HI, alpha * 0.7)
	)
	ShapePaint.circle(
		ci, center + Vector2(0.0, -1.2 * size), 2.2 * size, Color(UiPalette.BRASS_INK, alpha)
	)
	(
		ShapePaint
		. convex_polygon(
			ci,
			PackedVector2Array(
				[
					center + Vector2(-1.2, 0.0) * size,
					center + Vector2(1.2, 0.0) * size,
					center + Vector2(1.6, 4.0) * size,
					center + Vector2(-1.6, 4.0) * size,
				]
			),
			Color(UiPalette.BRASS_INK, alpha)
		)
	)


## 駒の胴に巻きついて締まる鎖の輪。`progress`(0→1)で広い輪から胴まで締まり、手前の正面に錠前を下げる。
static func wrap(item: CanvasItem, at: Vector2, progress: float, alpha: float, size := 1.0) -> void:
	if alpha <= 0.0 or progress <= 0.0:
		return
	var radius := WRAP * lerpf(WRAP_OPEN, 1.0, ease(progress, 0.5)) * size
	var count := int(TAU * radius.x / (LINK_STEP * size * 1.1))
	for i in range(count):
		var a := TAU * float(i) / float(count)
		var at_link := at + Vector2(cos(a) * radius.x, sin(a) * radius.y)
		link(item, at_link, a + PI * 0.5, i % 2 == 0, alpha, size)
	padlock(
		item, at + Vector2(0.0, radius.y + LOCK_BODY.y * size), progress * 2.0 - 1.0, alpha, size
	)
