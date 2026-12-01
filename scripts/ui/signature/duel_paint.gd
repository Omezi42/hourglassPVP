class_name DuelPaint
extends RefCounted
## 決闘の刻の演出(GameDesign.md 9章)の共通の部品。絵の板の印と同じ、金の鍔の細剣と金の縁の盾、
## 投げる手袋・握る籠手・月桂冠をコードで描く。`SignaturePaint` が行数の上限に近いため分けている。

## 細剣の刃の太さ・縁の太さ、鍔の半分の長さと太さ、椀と柄頭の半径、握りの長さ。
const BLADE := 2.4
const EDGE := 1.6
const QUILLON := 7.0
const QUILLON_WIDTH := 2.6
const CUP := 3.4
const POMMEL := 3.0
const GRIP := 9.0
## 交わる2本の細剣:鍔の位置(交点から)、刃の長さ、振り下ろす前の開き(ラジアン)。
const CROSS_GUARD := Vector2(22.0, 22.0)
const CROSS_LENGTH := 58.0
const CROSS_OPEN := 1.1
## 交わった瞬間の光の筋の長さと本数。
const FLASH := 26.0
const FLASH_RAYS := 8
## 盾の縁の太さと、下の尖りの弧の分割数。
const SHIELD_RIM := 2.6
const SHIELD_SEGMENTS := 8
## 手袋・籠手の指の数と間隔・太さ・長さ。
const FINGERS := 4
const FINGER_GAP := 3.2
const FINGER_WIDTH := 3.0
const FINGER_LENGTH := 10.0
## 月桂冠の葉の数と大きさ。
const LEAVES := 9
const LEAF := Vector2(6.0, 2.4)


## 細剣1本。`guard` は鍔の位置、`dir` は切っ先の向き、`length` は刃の長さ。
static func rapier(
	item: CanvasItem, guard: Vector2, dir: Vector2, length: float, alpha: float, size := 1.0
) -> void:
	if alpha <= 0.0:
		return
	var ci := item.get_canvas_item()
	var d := dir.normalized()
	var across := d.orthogonal() * QUILLON * size
	var tip := guard + d * length
	var pommel := guard - d * GRIP * size
	var blade := PackedVector2Array([guard, tip])
	ShapePaint.polyline(ci, blade, Color(UiPalette.INK_950, alpha), (BLADE + EDGE) * size, true)
	ShapePaint.polyline(ci, blade, Color(UiPalette.STEEL, alpha), BLADE * size, true)
	item.draw_line(
		guard + d * 4.0 * size, tip - d * length * 0.2, Color(UiPalette.IVORY, alpha), 0.8
	)
	var grip := PackedVector2Array([guard, pommel])
	ShapePaint.polyline(ci, grip, Color(UiPalette.INK_950, alpha), (3.0 + EDGE) * size, true)
	ShapePaint.polyline(ci, grip, Color(UiPalette.DUEL_GRIP, alpha), 3.0 * size, true)
	var bar := PackedVector2Array([guard - across, guard + across])
	ShapePaint.polyline(
		ci, bar, Color(UiPalette.INK_950, alpha), (QUILLON_WIDTH + EDGE) * size, true
	)
	ShapePaint.polyline(ci, bar, Color(UiPalette.GOLD, alpha), QUILLON_WIDTH * size, true)
	for at: Vector2 in [guard + d * 1.6 * size, pommel]:
		var r := (CUP if at != pommel else POMMEL) * size
		ShapePaint.circle(ci, at, r + EDGE * 0.6 * size, Color(UiPalette.INK_950, alpha))
		ShapePaint.circle(ci, at, r, Color(UiPalette.GOLD, alpha))


## 2本の細剣が左右から振り下ろされて `at` で交わる。`progress`(0→1)で開いた構えから交差まで振る。
static func clash(
	item: CanvasItem, at: Vector2, progress: float, alpha: float, size := 1.0
) -> void:
	if alpha <= 0.0 or progress <= 0.0:
		return
	for side: float in [-1.0, 1.0]:
		var guard := at + Vector2(side * CROSS_GUARD.x, CROSS_GUARD.y) * size
		var aim := (at - guard).normalized()
		var dir := aim.rotated(side * CROSS_OPEN * (1.0 - SignatureMove.back_out(progress)))
		rapier(item, guard, dir, CROSS_LENGTH * size, alpha, size)


## 刃が交わった瞬間の光。`progress`(0→1)で筋が伸びながら薄れる。
static func flash(
	item: CanvasItem, at: Vector2, progress: float, alpha: float, color := UiPalette.GOLD_HI
) -> void:
	if alpha <= 0.0 or progress <= 0.0 or progress >= 1.0:
		return
	var ci := item.get_canvas_item()
	var fade := alpha * (1.0 - progress)
	ShapePaint.circle(ci, at, 12.0 * (1.0 - progress * 0.5), Color(color, fade * 0.35))
	for i in range(FLASH_RAYS):
		var a := TAU * float(i) / float(FLASH_RAYS) + PI / float(FLASH_RAYS)
		var reach := FLASH * (0.6 + 0.4 * float(i % 2)) * ease(progress, 0.4)
		var ray := PackedVector2Array(
			[at + Vector2.from_angle(a) * 4.0, at + Vector2.from_angle(a) * reach]
		)
		ShapePaint.polyline(ci, ray, Color(color, fade), 2.0 * (1.0 - progress) + 0.6, true)
	ShapePaint.circle(ci, at, 4.0 * (1.0 - progress), Color(UiPalette.IVORY, fade))


## 上辺が平らで下が尖る盾の外周。`half` は半分の幅と高さ(画面座標、yは下向き)。
static func shield_points(center: Vector2, half: Vector2) -> PackedVector2Array:
	var shoulder := half.y - 1.7320508 * half.x
	var points := PackedVector2Array([center + Vector2(-half.x, -half.y)])
	points.append(center + Vector2(half.x, -half.y))
	for i in range(SHIELD_SEGMENTS + 1):
		var a := PI / 3.0 * float(i) / float(SHIELD_SEGMENTS)
		points.append(center + Vector2(-half.x, shoulder) + Vector2(cos(a), sin(a)) * half.x * 2.0)
	for i in range(1, SHIELD_SEGMENTS + 1):
		var a := PI - PI / 3.0 * float(SHIELD_SEGMENTS - i) / float(SHIELD_SEGMENTS)
		points.append(center + Vector2(half.x, shoulder) + Vector2(cos(a), sin(a)) * half.x * 2.0)
	return points


## 金の縁の盾。`field` の地に、明るい斜めの照り。
static func shield(
	item: CanvasItem, center: Vector2, half: Vector2, field: Color, alpha: float
) -> void:
	if alpha <= 0.0:
		return
	var ci := item.get_canvas_item()
	var grown := half + Vector2.ONE * EDGE
	ShapePaint.convex_polygon(ci, shield_points(center, grown), Color(UiPalette.INK_950, alpha))
	ShapePaint.convex_polygon(ci, shield_points(center, half), Color(UiPalette.GOLD, alpha))
	var inner := half - Vector2.ONE * SHIELD_RIM
	ShapePaint.convex_polygon(ci, shield_points(center, inner), Color(field, alpha))
	var glint := center + Vector2(-inner.x * 0.4, -inner.y * 0.45)
	var gloss := MirrorPaint.ellipse(glint, Vector2(inner.x * 0.22, inner.y * 0.14), -0.5)
	ShapePaint.convex_polygon(ci, gloss, Color(UiPalette.IVORY, alpha * 0.45))


## 白い手袋。`angle` で回し、`size` で大きさを掛ける。指を上にした形が角度0。
static func glove(
	item: CanvasItem, at: Vector2, angle: float, size: float, alpha: float, color := UiPalette.IVORY
) -> void:
	_hand(item, at, angle, size, 0.0, alpha, color)


## 鋼の籠手。`clench`(0→1)で開いた指を握り込む。
static func gauntlet(
	item: CanvasItem, at: Vector2, clench: float, size: float, alpha: float
) -> void:
	_hand(item, at, 0.0, size, clench, alpha, UiPalette.STEEL)


## 手のひら・親指・指・袖口。`clench` で指が縮んで拳の節になる。
static func _hand(
	item: CanvasItem,
	at: Vector2,
	angle: float,
	size: float,
	clench: float,
	alpha: float,
	color: Color
) -> void:
	if alpha <= 0.0:
		return
	var ci := item.get_canvas_item()
	var xf := Transform2D(angle, Vector2.ONE * size, 0.0, at)
	var ink := Color(UiPalette.INK_950, alpha)
	var fill := Color(color, alpha)
	var palm := Rect2(Vector2(-7.0, -6.0), Vector2(14.0, 13.0))
	var cuff := Rect2(Vector2(-8.0, 7.0), Vector2(16.0, 6.0))
	var reach := FINGER_LENGTH * (1.0 - clench) + 2.0
	var strokes: Array[PackedVector2Array] = []
	for i in range(FINGERS):
		var x := (float(i) - 1.5) * FINGER_GAP
		var lift := 1.0 - 0.2 * absf(float(i) - 1.5)
		strokes.append(
			PackedVector2Array([xf * Vector2(x, -4.0), xf * Vector2(x, -6.0 - reach * lift)])
		)
	strokes.append(
		PackedVector2Array([xf * Vector2(5.0, 1.0), xf * Vector2(10.0 - clench * 4.0, -5.0)])
	)
	for stroke in strokes:
		ShapePaint.polyline(ci, stroke, ink, (FINGER_WIDTH + EDGE) * size, true)
	ShapePaint.convex_polygon(ci, _box(xf, palm.grow(EDGE * 0.6)), ink)
	ShapePaint.convex_polygon(ci, _box(xf, cuff.grow(EDGE * 0.6)), ink)
	for stroke in strokes:
		ShapePaint.polyline(ci, stroke, fill, FINGER_WIDTH * size, true)
	ShapePaint.convex_polygon(ci, _box(xf, palm), fill)
	ShapePaint.convex_polygon(ci, _box(xf, cuff), Color(color.darkened(0.18), alpha))
	if clench > 0.0:
		var knuckle := PackedVector2Array([xf * Vector2(-6.0, -6.5), xf * Vector2(6.0, -6.5)])
		ShapePaint.polyline(ci, knuckle, Color(UiPalette.INK_950, alpha * clench), 4.2 * size, true)
		ShapePaint.polyline(
			ci, knuckle, Color(color.lightened(0.2), alpha * clench), 2.6 * size, true
		)


static func _box(xf: Transform2D, rect: Rect2) -> PackedVector2Array:
	return PackedVector2Array(
		[
			xf * rect.position,
			xf * Vector2(rect.end.x, rect.position.y),
			xf * rect.end,
			xf * Vector2(rect.position.x, rect.end.y),
		]
	)


## 月桂冠(上が開いた輪に、内と外へ交互に葉)。`radius` は横と縦の半径、`grown`(0→1)で下から葉が付く。
static func laurel(
	item: CanvasItem, center: Vector2, radius: Vector2, grown: float, alpha: float
) -> void:
	if alpha <= 0.0 or grown <= 0.0:
		return
	var ci := item.get_canvas_item()
	for side: float in [-1.0, 1.0]:
		var stem := PackedVector2Array()
		var shown := int(ceil(grown * float(LEAVES)))
		for i in range(shown + 1):
			var a := PI * 0.5 + side * PI * 0.8 * float(i) / float(LEAVES)
			stem.append(center + Vector2(cos(a) * radius.x, sin(a) * radius.y))
		ShapePaint.polyline(ci, stem, Color(UiPalette.INK_950, alpha), 3.0, true)
		ShapePaint.polyline(ci, stem, Color(UiPalette.LAUREL_GREEN.darkened(0.2), alpha), 1.6, true)
		for i in range(shown):
			var a := PI * 0.5 + side * PI * 0.8 * (float(i) + 0.5) / float(LEAVES)
			var at := center + Vector2(cos(a) * radius.x, sin(a) * radius.y)
			var tangent := Vector2(-sin(a) * radius.x, cos(a) * radius.y).normalized() * side
			var out := 1.0 if i % 2 == 0 else -1.0
			var tilt := (tangent + (at - center).normalized() * out * 0.8).angle()
			MirrorPaint.blob(
				item,
				at + Vector2.from_angle(tilt) * LEAF.x * 0.7,
				LEAF,
				UiPalette.LAUREL_GREEN,
				alpha,
				tilt
			)
