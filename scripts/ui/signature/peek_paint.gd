class_name PeekPaint
extends RefCounted
## 盗み見の刻の演出(GameDesign.md 9章)の共通の部品。絵の板の印と同じ真鍮の縁の切れ長の覗き窓と、
## 相手の札(裏向き)・写し取った札(青白い写し)・覗いた先へ伸びる光の筋をコードで描く。
## `SignaturePaint` が行数の上限に近いため分けている。

## 覗き窓の半分の大きさ(尖りまで・真ん中の厚み)と縁の太さ、輪郭の分割数。
const EYE := Vector2(20.0, 7.0)
const RIM := 2.6
const EDGE := 1.6
const SEGMENTS := 24
## 札の半分の大きさと縁の太さ。
const CARD := Vector2(9.0, 13.0)
const CARD_RIM := 1.6
## 光の筋の太さと、先の光の半径。
const BEAM := 2.2
const BEAM_GLOW := 9.0


## 相手のいる向き。出どころから自分の器(`own`)と反対の縦の向き。重なれば上。
static func toward_foe(from: Vector2, own: Vector2) -> Vector2:
	return Vector2.UP if own.y >= from.y else Vector2.DOWN


## 切れ長の覗き窓。`open`(0→1)で上半分を覆う覗き戸が上がり、奥の青白い光が強くなる。
static func window(
	item: CanvasItem, center: Vector2, open: float, alpha: float, size := 1.0
) -> void:
	if alpha <= 0.0:
		return
	var ci := item.get_canvas_item()
	var eye := _almond(center, EYE * size)
	var rim := ForesightPaint.grown(eye, center, RIM * size)
	ShapePaint.colored_polygon(
		ci, ForesightPaint.grown(rim, center, EDGE), Color(UiPalette.INK_950, alpha)
	)
	ShapePaint.colored_polygon(ci, rim, Color(UiPalette.SEAL_BRASS, alpha))
	ShapePaint.colored_polygon(ci, eye, Color(UiPalette.PEEK_DARK, alpha))
	var glow := clampf(open, 0.0, 1.0)
	ShapePaint.circle(
		ci, center, EYE.y * size * 1.1, Color(UiPalette.PEEK_LIGHT, alpha * (0.3 + 0.6 * glow))
	)
	ShapePaint.circle(ci, center, EYE.y * size * 0.45, Color(UiPalette.IVORY, alpha * glow))
	var lid_y := center.y - EYE.y * size * glow
	var lid := PackedVector2Array()
	for i in range(SEGMENTS / 2 + 1):
		if eye[i].y < lid_y:
			lid.append(eye[i])
	if lid.size() >= 2:
		var w := _half_width(lid_y - center.y, EYE * size)
		lid.insert(0, Vector2(center.x - w, lid_y))
		lid.append(Vector2(center.x + w, lid_y))
		ShapePaint.colored_polygon(ci, lid, Color(UiPalette.SEAL_BRASS.darkened(0.2), alpha))
	var outline := PackedVector2Array(rim)
	outline.append(rim[0])
	ShapePaint.polyline(ci, outline, Color(UiPalette.INK_950, alpha), EDGE, true)


## 札1枚。`copy` が偽なら裏向きの相手の札(紺の地に真鍮の縁)、真なら青白い写し。
static func card(
	item: CanvasItem, center: Vector2, angle: float, alpha: float, copy := false, size := 1.0
) -> void:
	if alpha <= 0.0:
		return
	var ci := item.get_canvas_item()
	var half := CARD * size
	var corners := PackedVector2Array()
	for v: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		corners.append(center + (half * v).rotated(angle))
	ShapePaint.convex_polygon(
		ci, ForesightPaint.grown(corners, center, CARD_RIM + EDGE), Color(UiPalette.INK_950, alpha)
	)
	var rim_color := UiPalette.PEEK_LIGHT if copy else UiPalette.SEAL_BRASS
	ShapePaint.convex_polygon(
		ci, ForesightPaint.grown(corners, center, CARD_RIM), Color(rim_color, alpha)
	)
	var face := UiPalette.IVORY if copy else UiPalette.CARD_BACK_TOP
	ShapePaint.convex_polygon(ci, corners, Color(face, alpha * (0.85 if copy else 1.0)))
	var mark := _almond(center, Vector2(half.x * 0.6, half.x * 0.22))
	var mark_color := UiPalette.PEEK_LIGHT if copy else UiPalette.SEAL_BRASS
	ShapePaint.colored_polygon(ci, _rotated(mark, center, angle), Color(mark_color, alpha))


## 光の筋。`a` から `b` への `reach`(0→1)まで伸び、先が光る。
static func beam(item: CanvasItem, a: Vector2, b: Vector2, reach: float, alpha: float) -> void:
	if alpha <= 0.0 or reach <= 0.0:
		return
	var ci := item.get_canvas_item()
	var tip := a.lerp(b, clampf(reach, 0.0, 1.0))
	var line := PackedVector2Array([a, tip])
	ShapePaint.polyline(ci, line, Color(UiPalette.PEEK_LIGHT, alpha * 0.35), BEAM * 3.0, true)
	ShapePaint.polyline(ci, line, Color(UiPalette.IVORY, alpha * 0.9), BEAM, true)
	ShapePaint.circle(ci, tip, BEAM_GLOW, Color(UiPalette.PEEK_LIGHT, alpha * 0.35))


## 横に寝た切れ長の形の輪郭(2つの弧)。
static func _almond(center: Vector2, half: Vector2) -> PackedVector2Array:
	var points := PackedVector2Array()
	var steps := SEGMENTS / 2
	for i in range(steps + 1):
		var x := -half.x + 2.0 * half.x * float(i) / float(steps)
		points.append(center + Vector2(x, -_arc_height(x, half)))
	for i in range(1, steps):
		var x := half.x - 2.0 * half.x * float(i) / float(steps)
		points.append(center + Vector2(x, _arc_height(x, half)))
	return points


## 切れ長の形の、横 `x` での弧の高さ。
static func _arc_height(x: float, half: Vector2) -> float:
	var r := (half.x * half.x + half.y * half.y) / (2.0 * half.y)
	return sqrt(maxf(r * r - x * x, 0.0)) - (r - half.y)


## 切れ長の形の、高さ `y` での半分の幅。
static func _half_width(y: float, half: Vector2) -> float:
	var r := (half.x * half.x + half.y * half.y) / (2.0 * half.y)
	var h := absf(y) + r - half.y
	return sqrt(maxf(r * r - h * h, 0.0))


static func _rotated(
	points: PackedVector2Array, center: Vector2, angle: float
) -> PackedVector2Array:
	var out := PackedVector2Array()
	for point in points:
		out.append(center + (point - center).rotated(angle))
	return out
