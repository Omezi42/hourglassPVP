class_name SandGroove
extends Control
## 砂の溜まった溝(Architecture.md 10.24節)。HPのような、減っていく大事な量を砂の長さで見せる。
##
## 少なくなると砂が赤くなり、縁にひびが入る。量が尽きた側は、溝が割れて残りの砂が流れきる(`play_break()`)。

const CORNER := 3.0
const RIM := 2.0
## 砂の端の斜面の幅(溝の高さに対する比)。
const TOE := 0.9
const DANGER_RATIO := 0.4
## 割れる演出の尺。前半でひびが走り、`SPLIT_AT` で2つに割れる。
const BREAK_SECONDS := 0.8
const SPLIT_AT := 0.4
## 割れた半分が落ちて傾く量。
const SPLIT_DROP := 9.0
const SPLIT_TILT := 0.10
const SPLIT_X := 0.62
const SPILL_GRAINS := 150
const TARGET_RIM := 2.5
const TARGET_RIM_AIMED := 4.0
const TARGET_GAP := 3.5
const TARGET_PULSE := 4.0
## ひびの道筋(溝の矩形に対する0〜1)。先の2本が量の少なさで順に入り、残りは割れるときだけ走る。
const CRACKS := [
	[Vector2(0.64, 0.0), Vector2(0.6, 0.35), Vector2(0.65, 0.6), Vector2(0.62, 1.0)],
	[Vector2(0.28, 1.0), Vector2(0.31, 0.62), Vector2(0.27, 0.34), Vector2(0.30, 0.0)],
	[Vector2(0.6, 0.35), Vector2(0.52, 0.55), Vector2(0.44, 0.3)],
	[Vector2(0.65, 0.6), Vector2(0.75, 0.42), Vector2(0.86, 0.7)],
]

## 溜まっている割合(0〜1)。
var ratio := 1.0:
	set(value):
		if ratio != value:
			ratio = value
			queue_redraw()
## これ以下になると砂が赤くなる。0なら赤くしない(少ないことが危険を意味しない量)。
var danger := DANGER_RATIO
## 縁に入っているひびの本数。
var cracks := 0:
	set(value):
		if cracks != value:
			cracks = value
			queue_redraw()
## 当たった瞬間の明るさ。
var flash := 0.0:
	set(value):
		if flash != value:
			flash = value
			queue_redraw()
## 攻撃の的になっている間、縁を赤く脈打たせる。
var targeted := false:
	set(value):
		targeted = value
		_rim.visible = value
		set_process(value)
## 狙う指が乗っている間は、縁を太く速く脈打たせる。
var aimed := false:
	set(value):
		if aimed != value:
			aimed = value
			_rim.repaint()
## こぼれる砂を出す先。
var grains: SandGrains

var _time := 0.0
## 割れる進み。負なら割れていない。
var _broken := -1.0
var _break_tween: Tween
var _rim: PaintedShape


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rim = PaintedShape.new(_paint_rim)
	_rim.visible = false
	add_child(_rim)
	set_process(false)
	resized.connect(_rim.repaint)


func _process(delta: float) -> void:
	_time += delta
	var speed := CardView.BRACE_PULSE_SPEED if aimed else TARGET_PULSE
	var pulse := (sin(_time * speed) + 1.0) * 0.5
	_rim.modulate.a = lerpf(CardView.BRACE_PULSE_MIN, CardView.BRACE_PULSE_MAX, pulse)


static func break_seconds() -> float:
	return BREAK_SECONDS * ShortFx.factor()


## 砂の端の位置(画面の上)。こぼれる砂と、浮く数字の出どころ。
func edge_global() -> Vector2:
	return get_global_transform() * Vector2(size.x * ratio, size.y * 0.5)


func sand_colors() -> Array:
	var palette := SandPalette.today()
	if ratio > danger:
		return [palette.sand_hi, palette.sand_mid, palette.sand_low]
	return [SandPalette.danger, SandPalette.health, SandPalette.health.darkened(0.2)]


## `from`(減る前の割合)から今の端までの砂をこぼす。
func spill(from: float, count: int) -> void:
	if grains == null or count <= 0:
		return
	var here := get_global_transform()
	var left := size.x * ratio
	var right := maxf(size.x * from, left + size.y)
	var center := here * Vector2((left + right) * 0.5, size.y * 0.8)
	var spray := SandGrains.spray(
		count, sand_colors(), Vector2((right - left) * 0.5, size.y * 0.3), Vector2(0.0, -70.0)
	)
	spray.spread = Vector2(170.0, 130.0)
	spray.life = 0.8
	spray.size = 3.4
	grains.burst(center, spray)


func play_break() -> void:
	_kill_break()
	var had := ratio
	_break_tween = create_tween()
	_break_tween.tween_method(_set_broken, 0.0, SPLIT_AT, break_seconds() * SPLIT_AT)
	_break_tween.tween_callback(
		func() -> void:
			ratio = 0.0
			spill(maxf(had, 0.5), SPILL_GRAINS)
	)
	_break_tween.tween_method(_set_broken, SPLIT_AT, 1.0, break_seconds() * (1.0 - SPLIT_AT))


func reset() -> void:
	_kill_break()
	_broken = -1.0
	ratio = 1.0
	cracks = 0
	flash = 0.0
	queue_redraw()


func _kill_break() -> void:
	if _break_tween != null and _break_tween.is_valid():
		_break_tween.kill()


func _set_broken(value: float) -> void:
	_broken = value
	queue_redraw()


func _draw() -> void:
	var palette := SandPalette.today()
	var ci := get_canvas_item()
	var rect := Rect2(Vector2.ZERO, size)
	if _broken < SPLIT_AT:
		UiKit.fill(ci, UiKit.rr(rect.grow(RIM), CORNER), palette.plate_low)
		_draw_sand(ci)
		var grown := clampf(_broken / SPLIT_AT, 0.0, 1.0)
		for i in CRACKS.size():
			_draw_crack(CRACKS[i], 1.0 if i < cracks else grown, palette)
		if flash > 0.0:
			UiKit.fill(ci, UiKit.rr(rect, CORNER), Color(palette.text, 0.5 * flash))
		return
	var fall := smoothstep(0.0, 1.0, (_broken - SPLIT_AT) / (1.0 - SPLIT_AT))
	var alpha := 1.0 - smoothstep(0.55, 1.0, fall) * 0.6
	var split := size.x * SPLIT_X
	for side: float in [-1.0, 1.0]:
		var half := Rect2(-RIM, -RIM, split, size.y + RIM * 2.0)
		if side > 0.0:
			half = Rect2(split + 2.0, -RIM, size.x - split, size.y + RIM * 2.0)
		var turn := Transform2D(side * SPLIT_TILT * fall, Vector2(split, 0.0))
		turn.origin.y += SPLIT_DROP * fall
		var shape := turn * (Transform2D(0.0, Vector2(-split, 0.0)) * _jagged(half, side))
		ShapePaint.colored_polygon(ci, shape, Color(palette.plate_low, alpha))


## 割れ口だけがぎざぎざの矩形。
func _jagged(rect: Rect2, side: float) -> PackedVector2Array:
	var cut := rect.end.x if side < 0.0 else rect.position.x
	var whole := rect.position.x if side < 0.0 else rect.end.x
	return PackedVector2Array(
		[
			Vector2(whole, rect.position.y),
			Vector2(cut + 4.0, rect.position.y),
			Vector2(cut - 5.0, lerpf(rect.position.y, rect.end.y, 0.35)),
			Vector2(cut + 5.0, lerpf(rect.position.y, rect.end.y, 0.65)),
			Vector2(cut - 2.0, rect.end.y),
			Vector2(whole, rect.end.y),
		]
	)


func _draw_sand(ci: RID) -> void:
	if ratio <= 0.0:
		return
	var width := size.x * clampf(ratio, 0.0, 1.0)
	var toe := minf(size.y * TOE, size.x - width)
	var colors := sand_colors()
	var points := PackedVector2Array(
		[
			Vector2.ZERO,
			Vector2(width, 0.0),
			Vector2(width + toe, size.y),
			Vector2(0.0, size.y),
		]
	)
	UiKit.vgrad(ci, points, [[0.0, colors[0]], [1.0, colors[2]]], true)


func _draw_crack(path: Array, length: float, palette: SandPalette) -> void:
	if length <= 0.0:
		return
	var points := PackedVector2Array()
	for point: Vector2 in path:
		points.append(size * point)
	var drawn := PackedVector2Array([points[0]])
	var steps := (points.size() - 1) * length
	for i in range(1, points.size()):
		if steps < i:
			drawn.append(points[i - 1].lerp(points[i], maxf(steps - (i - 1), 0.0)))
			break
		drawn.append(points[i])
	var ci := get_canvas_item()
	ShapePaint.polyline(ci, drawn, palette.plate_low, 2.0, true)
	var lit := Transform2D(0.0, Vector2(1.2, 0.0)) * drawn
	ShapePaint.polyline(ci, lit, Color(palette.text, 0.5), 0.8, true)


func _paint_rim(shape: PaintedShape) -> void:
	var width := TARGET_RIM_AIMED if aimed else TARGET_RIM
	var ring := UiKit.rr(Rect2(Vector2.ZERO, size).grow(TARGET_GAP), CORNER + TARGET_GAP * 0.5)
	UiKit.stroke(shape.get_canvas_item(), ring, SandPalette.foe, width)
