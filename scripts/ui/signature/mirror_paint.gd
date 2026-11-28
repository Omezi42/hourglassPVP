class_name MirrorPaint
extends RefCounted
## 写し身の刻の演出(GameDesign.md 9章)の共通の部品。銀の縁の鏡と、写しとして抜け出す淡い砂時計の影、
## 反転の型の水色の輪をコードで描く。`SignaturePaint` が行数の上限に近いため分けている。

const SEGMENTS := 28
const RIM := 2.6
const EDGE := 1.6
## 鏡面を斜めによぎる照りの傾きと太さ。
const GLARE_SLANT := 0.7
const GLARE := 3.0
## 写しの影(砂時計の形)の半分の高さに対する、くびれ・板の幅の比。
const GHOST_NECK := 0.12
const GHOST_PLATE := 0.78
const SPIN_REACH := 36.0


## 楕円の縁の点。`tilt` で傾ける。
static func ellipse(
	center: Vector2, radius: Vector2, tilt := 0.0, segments := SEGMENTS
) -> PackedVector2Array:
	var points := PackedVector2Array()
	for i in range(segments):
		var a := TAU * float(i) / float(segments)
		points.append(center + Vector2(cos(a) * radius.x, sin(a) * radius.y).rotated(tilt))
	return points


## 楕円を、濃い縁・塗り・縁の線の順で描く。
static func blob(
	item: CanvasItem, center: Vector2, radius: Vector2, fill: Color, alpha: float, tilt := 0.0
) -> void:
	if alpha <= 0.0 or radius.x <= 0.0 or radius.y <= 0.0:
		return
	var ci := item.get_canvas_item()
	var rim := ellipse(center, radius + Vector2(EDGE, EDGE), tilt)
	ShapePaint.convex_polygon(ci, rim, Color(UiPalette.INK_950, alpha))
	ShapePaint.convex_polygon(ci, ellipse(center, radius, tilt), Color(fill, fill.a * alpha))


## 銀の縁の楕円の鏡。`sweep`(0→1)で照りが左から右へよぎる(0以下・1以上なら照りなし)。`tilt` で傾ける。
## `rim` は縁の色(既定は銀)。
static func pane(
	item: CanvasItem,
	center: Vector2,
	radius: Vector2,
	alpha: float,
	sweep := -1.0,
	tilt := 0.0,
	rim := UiPalette.MIRROR_RIM
) -> void:
	if alpha <= 0.0:
		return
	var ci := item.get_canvas_item()
	var outline := ellipse(center, radius + Vector2.ONE * (RIM + EDGE), tilt)
	ShapePaint.convex_polygon(ci, outline, Color(UiPalette.INK_950, alpha))
	ShapePaint.convex_polygon(
		ci, ellipse(center, radius + Vector2.ONE * RIM, tilt), Color(rim, alpha)
	)
	ShapePaint.convex_polygon(
		ci, ellipse(center, radius, tilt), Color(UiPalette.MIRROR_FACE, alpha)
	)
	if sweep > 0.0 and sweep < 1.0:
		var x := lerpf(-radius.x * 1.4, radius.x * 1.4, sweep)
		for k in range(2):
			var offset := x - float(k) * GLARE * 2.4
			var half_h := radius.y * sqrt(maxf(1.0 - pow(offset / radius.x, 2.0), 0.0)) * 0.8
			if half_h <= 0.0:
				continue
			var a := center + Vector2(offset + half_h * GLARE_SLANT, -half_h)
			var b := center + Vector2(offset - half_h * GLARE_SLANT, half_h)
			item.draw_line(a, b, Color(UiPalette.IVORY, alpha * (0.9 - 0.4 * k)), GLARE - k)


## 写しとして抜け出す淡い砂時計の影。`half_h` は半分の高さ、`fill` は面の色(縁は濃い線)。
static func ghost(
	item: CanvasItem, center: Vector2, half_h: float, fill: Color, alpha: float
) -> void:
	if alpha <= 0.0:
		return
	var w := half_h * GHOST_PLATE
	var neck := half_h * GHOST_NECK
	var shape := PackedVector2Array(
		[
			center + Vector2(-w, -half_h),
			center + Vector2(w, -half_h),
			center + Vector2(neck, 0.0),
			center + Vector2(w, half_h),
			center + Vector2(-w, half_h),
			center + Vector2(-neck, 0.0),
		]
	)
	var ci := item.get_canvas_item()
	ShapePaint.colored_polygon(ci, shape, Color(fill, fill.a * alpha))
	var rim := shape.duplicate()
	rim.append(shape[0])
	ShapePaint.polyline(ci, rim, Color(UiPalette.INK_950, alpha), 1.6, true)


## 反転の型の水色の輪。`progress` は0→1で広がりながら薄れる。
static func spin_ring(item: CanvasItem, center: Vector2, progress: float, alpha: float) -> void:
	if alpha <= 0.0 or progress <= 0.0 or progress >= 1.0:
		return
	ShapePaint.arc(
		item.get_canvas_item(),
		center,
		SPIN_REACH * ease(progress, 0.4),
		0.0,
		TAU,
		40,
		Color(SignaturePaint.SPIN, alpha * 0.8 * (1.0 - progress)),
		2.4,
		true
	)
