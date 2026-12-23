class_name PackSealPaint
extends RefCounted
## パックの封(GameDesign.md 21章)。器の首で交わる2本の撚り紐と、その上の封蝋。長さはすべて器の高さに対する比。

## 紐を掛ける半幅と、端の上下の開き。中ほどは器の丸みに沿って手前へふくらむ。
const REACH := 0.262
const SPREAD := 0.105
const BULGE := 0.022
const ROPE := 0.017
const ROPE_POINTS := 14
## 撚り目の間隔と傾き(紐の太さに対する比)。
const TWIST_STEP := 1.0
const TWIST_LEAN := 0.42
const WAX := 0.066
const WAX_POINTS := 40
## 蝋の縁の、押したときにはみ出した形。
const WAX_LOBES: Array[Vector2] = [Vector2(3.0, 0.045), Vector2(5.0, 0.035), Vector2(8.0, 0.018)]
const STAMP := 0.70
const MARK := 0.40
const MARK_WIDE := 0.80
const MARK_NECK := 0.14
const STAMP_DROP := Vector2(0.05, 0.08)

static var _rope := [
	SandPalette.lch(0.30, 0.09, 22.0),
	SandPalette.lch(0.46, 0.14, 24.0),
	SandPalette.lch(0.62, 0.14, 34.0),
]
static var _wax := [
	SandPalette.lch(0.27, 0.10, 22.0),
	SandPalette.lch(0.41, 0.15, 24.0),
	SandPalette.lch(0.53, 0.18, 26.0),
	SandPalette.lch(0.66, 0.15, 34.0),
]


## 砕けた蝋の色。
static func wax_colors() -> Array:
	return _wax


## `neck` は首の中央、`tall` は器の高さ。`slip` は紐が解けて下がった量(0〜1)。
static func cords(canvas: CanvasItem, neck: Vector2, tall: float, slip := 0.0) -> void:
	for way: float in [-1.0, 1.0]:
		var points := PackedVector2Array()
		for i in ROPE_POINTS:
			var along := float(i) / (ROPE_POINTS - 1) * 2.0 - 1.0
			var drop := absf(along) * slip * slip * 0.5
			var high := along * SPREAD * way + BULGE * (1.0 - along * along) + drop
			points.append(neck + Vector2(along * REACH * (1.0 - slip * 0.3), high) * tall)
		_twine(canvas, points, tall * ROPE, 1.0 - slip)


## 撚り紐1本。暗い縁・地・撚り目の照りの順に重ねる。
static func _twine(
	canvas: CanvasItem, points: PackedVector2Array, wide: float, alpha: float
) -> void:
	var ci := canvas.get_canvas_item()
	ShapePaint.polyline(ci, points, Color(_rope[0], alpha), wide * 1.35, true)
	ShapePaint.polyline(ci, points, Color(_rope[1], alpha), wide * 0.9, true)
	var step := maxf(wide * TWIST_STEP, 2.5)
	var since := 0.0
	for i in points.size() - 1:
		var way := points[i].direction_to(points[i + 1])
		var length := points[i].distance_to(points[i + 1])
		var side := way.orthogonal()
		while since < length:
			var at := points[i] + way * since
			var lean := (side + way * TWIST_LEAN * 2.0) * wide * 0.36
			canvas.draw_line(at - lean, at + lean, Color(_rope[2], alpha), wide * 0.26, true)
			since += step
		since -= length


## 封蝋。押された縁の盛り上がりと、砂時計の印。
static func wax(canvas: CanvasItem, at: Vector2, tall: float, tint := Color.WHITE) -> void:
	var ci := canvas.get_canvas_item()
	var radius := tall * WAX
	UiKit.glow(
		ci, at + Vector2(0.12, 0.30) * radius, Vector2.ONE * radius * 1.5, Color(_wax[0], 0.55)
	)
	UiKit.fill(ci, _blob(at + Vector2(0.05, 0.10) * radius, radius), _wax[0] * tint)
	UiKit.vgrad(
		ci,
		_blob(at, radius),
		[[0.0, _wax[3] * tint], [0.35, _wax[2] * tint], [1.0, _wax[1] * tint]]
	)
	var bed := radius * STAMP
	UiKit.fill(ci, UiKit.ellipse(at, Vector2.ONE * bed), _wax[1] * tint)
	UiKit.fill(
		ci, UiKit.ellipse(at + Vector2(0.04, 0.07) * bed, Vector2.ONE * bed * 0.93), _wax[2] * tint
	)
	_mark(ci, at + STAMP_DROP * bed, radius * MARK, _wax[0] * tint)
	_mark(ci, at, radius * MARK, _wax[3] * tint)


static func _blob(at: Vector2, radius: float) -> PackedVector2Array:
	var points := PackedVector2Array()
	for i in WAX_POINTS:
		var angle := TAU * i / WAX_POINTS
		var out := 1.0
		for lobe in WAX_LOBES:
			out += sin(angle * lobe.x + lobe.x) * lobe.y
		points.append(at + Vector2.from_angle(angle) * radius * out)
	return points


## 砂時計の影。上下の部屋を1つずつ塗る。
static func _mark(ci: RID, at: Vector2, half: float, color: Color) -> void:
	for way: float in [-1.0, 1.0]:
		var room := PackedVector2Array(
			[
				at + Vector2(-MARK_WIDE, way) * half,
				at + Vector2(MARK_WIDE, way) * half,
				at + Vector2(MARK_NECK, 0.0) * half,
				at + Vector2(-MARK_NECK, 0.0) * half,
			]
		)
		UiKit.fill(ci, room, color)
