class_name SandMat
extends Control
## 砂に敷いたプレイマット(GameDesign.md 9章)。奥へすぼまる1枚の布で、縁の帯に織り柄、地に薄い模様。
## 縁へ砂を吹き寄せて、置いただけに見えないようにする。
##
## 地の明るさは、上に載る名前と数字(夜の色の字)が読める範囲に保つ(`PlaymatLibrary` の `cloth`。Architecture.md 10.7.1節)。

## 布を広げて測った大きさ。模様はこの上に描き、置く台形へ写す。奥行きは台形に合わせて伸ばす(`_flat()`)。
const FLAT := Vector2(1080.0, 230.0)
## 寝かせた布の奥行きが、画面で縮んで見える割合。
const LYING_DEPTH := 0.817
## 対局の横画面で敷く台形(左上から時計回り)。
const LYING: Array[Vector2] = [
	Vector2(172.0, 374.0), Vector2(1108.0, 374.0), Vector2(1180.0, 562.0), Vector2(100.0, 562.0)
]
const BAND := 24.0
const HEM := 5.0
const HEM_LINE := 2.0
const MOTIF_STEP := 27.0
const MOTIF := 6.5
## 刺し子の升と、石畳の段の奥行き(布を広げた面で)。
const STITCH := 45.0
const COURSE := 36.0
const FRINGE_STEP := 9.0
const FRINGE := 13.0
const FRINGE_WIDTH := 2.6
const FRINGE_ACROSS := 4.0
const CORNER := 44.0
const PATTERN_ALPHA := 0.34
## 地の上を走る糸の模様。名前と一言の後ろを通るので、帯の柄より薄くする。
const THREAD_ALPHA := 0.45
const STEPS := 40
const SHADOW := Vector2(0.0, 5.0)
const SHADOW_ALPHA := 0.35
## 縁へ寄せる砂(布を広げた面の割合の位置 → 高さ)。
const DRIFTS := {
	Vector2(0.03, 1.0): 190.0,
	Vector2(0.99, 0.72): 150.0,
	Vector2(0.60, 1.02): 120.0,
	Vector2(0.0, 0.12): 90.0,
	Vector2(0.86, 0.0): 70.0,
}

var mat_id := PlaymatLibrary.DEFAULT_ID:
	set(value):
		mat_id = value
		visible = value != PlaymatLibrary.NONE_ID
		_cloth.repaint()
## 布だけに掛ける色(相手の砂丘は暗く冷えているため)。
var shade := Color.WHITE
var _corners := PackedVector2Array(LYING)
var _cloth := PaintedShape.new(func(shape: PaintedShape) -> void: paint(shape, mat_id, _corners))
var _drifts: Array[SandFoot] = []


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	add_child(_cloth)
	for i in DRIFTS.size():
		var drift := SandFoot.new(SandFoot.Part.DRIFT)
		_drifts.append(drift)
		add_child(drift)


## 下の砂に合わせて敷く。`corners` は左上から時計回り。
func lay(ground: SandGround, corners := PackedVector2Array(LYING)) -> void:
	_corners = corners
	_cloth.repaint()
	var zoom := (corners[2].x - corners[3].x) / FLAT.x
	var i := 0
	for spot: Vector2 in DRIFTS:
		var at := _onto(_corners, spot * _flat(_corners))
		_drifts[i].settle(ground, at, at, DRIFTS[spot] * zoom, 1.0)
		_drifts[i].self_modulate = ground.tint
		i += 1


## 地形の明るさに合わせる(手番の切り替わり)。
func tone(color: Color) -> void:
	_cloth.modulate = color * shade
	for drift in _drifts:
		drift.self_modulate = color


## 布1枚。`corners` は左上から時計回り。
static func paint(canvas: CanvasItem, id: String, corners: PackedVector2Array) -> void:
	if id == PlaymatLibrary.NONE_ID:
		return
	var mat := PlaymatLibrary.get_mat(id)
	var ci := canvas.get_canvas_item()
	var cloth: Color = mat["cloth"]
	var border: Color = mat["border"]
	var thread: Color = mat["thread"]
	var zoom := (corners[2].x - corners[3].x) / FLAT.x
	var under := PackedVector2Array()
	for corner in corners:
		under.append(corner + SHADOW * zoom)
	UiKit.fill(ci, under, Color(SandPalette.today().plate_low, SHADOW_ALPHA))
	_fringe(ci, corners, border.lerp(thread, 0.55), zoom)
	var whole := Rect2(Vector2.ZERO, _flat(corners))
	_fill(ci, corners, whole, border.lightened(0.04), border.darkened(0.10))
	var field := whole.grow(-BAND)
	_fill(ci, corners, field, cloth.darkened(0.05), cloth.lightened(0.05))
	var ink := Color(cloth.lerp(border, 0.75), PATTERN_ALPHA)
	_pattern(ci, corners, field, int(mat["weave"]), ink, Color(thread, THREAD_ALPHA), zoom)
	for inset: float in [HEM, BAND - HEM, BAND + HEM]:
		_outline(ci, corners, whole.grow(-inset), thread, HEM_LINE * zoom)
	_motifs(ci, corners, thread)
	if bool(mat["corners"]):
		_corner_pieces(ci, corners, field, border, thread)


## この台形に置く布を広げた大きさ。帯と織り柄の太さが、縦横で同じに見えるようにする。
static func _flat(corners: PackedVector2Array) -> Vector2:
	var zoom := (corners[2].x - corners[3].x) / FLAT.x
	return Vector2(FLAT.x, (corners[3].y - corners[0].y) / zoom / LYING_DEPTH)


## 広げた布の上の点を、置いた台形へ写す。
static func _onto(corners: PackedVector2Array, at: Vector2) -> Vector2:
	var rate := at / _flat(corners)
	return corners[0].lerp(corners[1], rate.x).lerp(corners[3].lerp(corners[2], rate.x), rate.y)


static func _run(corners: PackedVector2Array, points: PackedVector2Array) -> PackedVector2Array:
	var made := PackedVector2Array()
	for point in points:
		made.append(_onto(corners, point))
	return made


static func _box(corners: PackedVector2Array, rect: Rect2) -> PackedVector2Array:
	var points := PackedVector2Array(
		[
			rect.position,
			Vector2(rect.end.x, rect.position.y),
			rect.end,
			Vector2(rect.position.x, rect.end.y),
		]
	)
	return _run(corners, points)


static func _fill(
	ci: RID, corners: PackedVector2Array, rect: Rect2, top: Color, low: Color
) -> void:
	ShapePaint.polygon(ci, _box(corners, rect), PackedColorArray([top, top, low, low]))


static func _outline(
	ci: RID, corners: PackedVector2Array, rect: Rect2, color: Color, width: float
) -> void:
	var points := _box(corners, rect)
	points.append(points[0])
	ShapePaint.polyline(ci, points, color, width, true)


## 左右の端の房。
static func _fringe(ci: RID, corners: PackedVector2Array, color: Color, zoom: float) -> void:
	var flat := _flat(corners)
	var y := FRINGE_STEP * 0.5
	var i := 0
	while y < flat.y:
		var sway := FRINGE_ACROSS * (float(i % 3) - 1.0)
		for side: float in [0.0, 1.0]:
			var out := FRINGE if side > 0.0 else -FRINGE
			var root := Vector2(flat.x * side, y)
			var line := PackedVector2Array([root, root + Vector2(out, sway)])
			ShapePaint.polyline(ci, _run(corners, line), color, FRINGE_WIDTH * zoom, true)
		y += FRINGE_STEP
		i += 1


## 縁の帯に並ぶ菱の織り柄。
static func _motifs(ci: RID, corners: PackedVector2Array, color: Color) -> void:
	var flat := _flat(corners)
	var middle := BAND * 0.5
	var count := roundi((flat.x - BAND) / MOTIF_STEP)
	for i in count + 1:
		var x := middle + (flat.x - BAND) * i / count
		_diamond(ci, corners, Vector2(x, middle), MOTIF, color)
		_diamond(ci, corners, Vector2(x, flat.y - middle), MOTIF, color)
	var rows := roundi((flat.y - BAND) / MOTIF_STEP)
	for i in range(1, rows):
		var y := middle + (flat.y - BAND) * i / rows
		_diamond(ci, corners, Vector2(middle, y), MOTIF, color)
		_diamond(ci, corners, Vector2(flat.x - middle, y), MOTIF, color)


static func _diamond(
	ci: RID, corners: PackedVector2Array, at: Vector2, half: float, color: Color
) -> void:
	var points := PackedVector2Array(
		[
			at - Vector2(half, 0.0),
			at - Vector2(0.0, half * 0.8),
			at + Vector2(half, 0.0),
			at + Vector2(0.0, half * 0.8),
		]
	)
	UiKit.fill(ci, _run(corners, points), color)


## 豪華な品だけの、四隅の当て布。
static func _corner_pieces(
	ci: RID, corners: PackedVector2Array, field: Rect2, border: Color, thread: Color
) -> void:
	for spot: Vector2 in [Vector2.ZERO, Vector2(1.0, 0.0), Vector2.ONE, Vector2(0.0, 1.0)]:
		var root := field.position + field.size * spot
		var way := Vector2.ONE - spot * 2.0
		var patch := PackedVector2Array(
			[root, root + Vector2(CORNER * way.x, 0.0), root + Vector2(0.0, CORNER * way.y)]
		)
		UiKit.fill(ci, _run(corners, patch), border)
		var line := PackedVector2Array([patch[1], patch[2]])
		ShapePaint.polyline(ci, _run(corners, line), thread, HEM_LINE, true)
		_diamond(ci, corners, root + way * CORNER * 0.3, MOTIF * 1.2, thread)


static func _pattern(
	ci: RID,
	corners: PackedVector2Array,
	field: Rect2,
	weave: int,
	ink: Color,
	thread: Color,
	zoom: float
) -> void:
	match weave:
		PlaymatLibrary.Weave.RIPPLE:
			_ripple(ci, corners, field, ink, zoom)
		PlaymatLibrary.Weave.LATTICE:
			_stitches(ci, corners, field, thread, zoom)
		PlaymatLibrary.Weave.MASONRY:
			_masonry(ci, corners, field, ink, zoom)
		PlaymatLibrary.Weave.STARS:
			_stars(ci, corners, field, thread, zoom)
		_:
			_vines(ci, corners, field, thread, zoom)


## 砂紋。並んで寄せる波の線。
static func _ripple(
	ci: RID, corners: PackedVector2Array, field: Rect2, ink: Color, zoom: float
) -> void:
	var y := field.position.y + 14.0
	var row := 0
	while y < field.end.y - 6.0:
		var points := PackedVector2Array()
		for i in STEPS * 2 + 1:
			var x := lerpf(field.position.x + 8.0, field.end.x - 8.0, i / (STEPS * 2.0))
			var wave := sin(x * 0.021 + row * 0.9) * 5.0 + sin(x * 0.008 - row * 0.35) * 4.0
			points.append(Vector2(x, clampf(y + wave, field.position.y + 4.0, field.end.y - 4.0)))
		ShapePaint.polyline(ci, _run(corners, points), ink, 2.2 * zoom, true)
		y += 13.0
		row += 1


## 刺し子。糸目を残した斜めの格子と、升目の中の小さな十字。
static func _stitches(
	ci: RID, corners: PackedVector2Array, field: Rect2, thread: Color, zoom: float
) -> void:
	var rows := roundi(field.size.y / STITCH)
	var step := field.size.y / rows
	var columns := roundi(field.size.x / step)
	var pitch := field.size.x / columns
	for row in rows:
		for column in columns:
			var at := field.position + Vector2(column * pitch, row * step)
			for line: Array in [
				[at, at + Vector2(pitch, step)], [at + Vector2(pitch, 0.0), at + Vector2(0.0, step)]
			]:
				for dash in 5:
					var from: Vector2 = (line[0] as Vector2).lerp(line[1], (dash + 0.2) / 5.0)
					var to: Vector2 = (line[0] as Vector2).lerp(line[1], (dash + 0.8) / 5.0)
					var run := _run(corners, PackedVector2Array([from, to]))
					ShapePaint.polyline(ci, run, thread, 1.7 * zoom, true)
			_diamond(ci, corners, at + Vector2(pitch * 0.5, 0.0) + Vector2(0.0, 5.0), 2.6, thread)


## 石畳。段ごとに半分ずらした目地。
static func _masonry(
	ci: RID, corners: PackedVector2Array, field: Rect2, ink: Color, zoom: float
) -> void:
	var rows := roundi(field.size.y / COURSE)
	var tall := field.size.y / rows
	var wide := tall * 2.2
	for row in rows:
		var y := field.position.y + tall * row
		if row > 0:
			var joint := PackedVector2Array([Vector2(field.position.x, y), Vector2(field.end.x, y)])
			ShapePaint.polyline(ci, _run(corners, joint), ink, 2.6 * zoom, true)
		var x := field.position.x + wide * (0.5 if row % 2 == 0 else 1.0)
		while x < field.end.x - 6.0:
			var joint := PackedVector2Array([Vector2(x, y), Vector2(x, y + tall)])
			ShapePaint.polyline(ci, _run(corners, joint), ink, 2.6 * zoom, true)
			x += wide


## 星図。星と、近い星どうしを結ぶ線。
static func _stars(
	ci: RID, corners: PackedVector2Array, field: Rect2, thread: Color, zoom: float
) -> void:
	var random := RandomNumberGenerator.new()
	random.seed = 20260904
	var points := PackedVector2Array()
	var room := field.grow(-14.0)
	for i in 40:
		var rate := Vector2(random.randf(), random.randf())
		points.append(room.position + room.size * rate)
	for i in points.size():
		for j in range(i + 1, points.size()):
			if points[i].distance_to(points[j]) < 74.0:
				var line := _run(corners, PackedVector2Array([points[i], points[j]]))
				ShapePaint.polyline(ci, line, Color(thread, 0.32), 1.3 * zoom, true)
	for i in points.size():
		_diamond(ci, corners, points[i], 3.0 if i % 4 else 6.0, thread)


## 唐草。左右へ流れる蔓と、互い違いの葉。
static func _vines(
	ci: RID, corners: PackedVector2Array, field: Rect2, thread: Color, zoom: float
) -> void:
	for side: float in [-1.0, 1.0]:
		var base := field.get_center().y + side * field.size.y * 0.28
		var points := PackedVector2Array()
		for i in STEPS * 3 + 1:
			var x := lerpf(field.position.x + 50.0, field.end.x - 50.0, i / (STEPS * 3.0))
			points.append(Vector2(x, base + sin(x * 0.042) * 13.0))
		ShapePaint.polyline(ci, _run(corners, points), thread, 2.4 * zoom, true)
		var turn := field.position.x + 50.0 + PI / 0.084
		var way := 1.0
		while turn < field.end.x - 50.0:
			var curl := PackedVector2Array()
			for i in 15:
				var angle := i / 14.0 * PI * 1.6
				var reach := lerpf(15.0, 4.0, i / 14.0)
				var out := Vector2(sin(angle), way * cos(angle)) * reach
				curl.append(Vector2(turn, base + way * -4.0) + out)
			ShapePaint.polyline(ci, _run(corners, curl), thread, 2.0 * zoom, true)
			_diamond(ci, corners, Vector2(turn, base - way * 5.0), 4.0, thread)
			turn += PI / 0.042
			way = -way
