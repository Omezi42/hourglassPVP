class_name SandTraces
extends Control
## 砂の面に残る跡(Architecture.md 10.24節)。足元に広がる波紋・滑った駒の轍・崩れた器の小山。
## 地形と駒のあいだに敷く1枚。どれも形は1度だけ描き、動かすのは値と濃さだけにする。

const RIPPLE_SHADER := preload("res://resources/shaders/sand/ripple.gdshader")
const RIPPLE_SECONDS := 0.5
const RIPPLE_FLAT := 0.26
const RIPPLE_PAD := 8.0
## 溝の暗い側と、縁の明るい側。
const DARK_SHADE := 0.35
const LIT_SHADE := 0.25
const GROOVE_SECONDS := 1.6
const GROOVE_FADE := 1.0
const GROOVE_HALF := 15.0
const GROOVE_DARK := 4.0
const GROOVE_LIT := 1.6
const GROOVE_ALPHA := 0.6
## 小山の形(半幅1・高さ1の中の、左から右の点)。左の裾が長い。
const HEAP_SHAPE: Array[Vector2] = [
	Vector2(-1.0, 0.0),
	Vector2(-0.72, -0.22),
	Vector2(-0.42, -0.70),
	Vector2(-0.14, -1.0),
	Vector2(0.12, -0.92),
	Vector2(0.42, -0.50),
	Vector2(0.74, -0.14),
	Vector2(1.0, 0.0),
]

var _idle: Array[ColorRect] = []


## 小山。`rise` で高さ、`queue_free()` で消す。
class Heap:
	extends PaintedShape
	var rise := 0.0:
		set(value):
			rise = value
			scale = Vector2(half, height * value)
			visible = value > 0.0
	var half := 1.0
	var height := 1.0
	var colors: Array = []

	func _init(ground: SandGround, half_width: float, full_height: float) -> void:
		super(_paint_heap)
		half = half_width
		height = full_height
		colors = ground.dust
		modulate = ground.tint
		rise = 0.0

	func _paint_heap(_shape: PaintedShape) -> void:
		var smooth_points := PackedVector2Array()
		var last := HEAP_SHAPE.size() - 1
		for i in last:
			for step in 4:
				smooth_points.append(
					HEAP_SHAPE[i].cubic_interpolate(
						HEAP_SHAPE[i + 1],
						HEAP_SHAPE[maxi(i - 1, 0)],
						HEAP_SHAPE[mini(i + 2, last)],
						step / 4.0
					)
				)
		smooth_points.append(HEAP_SHAPE[last])
		UiKit.vgrad(get_canvas_item(), smooth_points, [[0.0, colors[0]], [1.0, colors[1]]])


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## シェーダーの準備を先に済ませておく(初めて出た瞬間に止まらないように)。見えない濃さで1度だけ描く。
func warm_up() -> void:
	var ripple := _take_ripple()
	ripple.modulate.a = 0.0
	ripple.visible = true
	var tween := create_tween()
	tween.tween_interval(RIPPLE_SECONDS)
	tween.tween_callback(_give_back.bind(ripple))


## 足元 `at` に波紋を1つ広げる。`inward` なら外から足元へ縮む(払拭)。
func ripple(
	ground: SandGround, at: Vector2, radius: float, seconds := RIPPLE_SECONDS, inward := false
) -> void:
	var lit: Color = ground.dust[0]
	var dark: Color = ground.dust[1]
	tinted_ripple(at, radius, lit.lightened(LIT_SHADE), dark.darkened(DARK_SHADE), seconds, inward)


func tinted_ripple(
	at: Vector2, radius: float, lit: Color, dark: Color, seconds: float, inward: bool
) -> void:
	var shape := _take_ripple()
	var box := Vector2(radius, radius * RIPPLE_FLAT) * 2.0 + Vector2.ONE * RIPPLE_PAD
	shape.position = at - box * 0.5
	shape.size = box
	shape.modulate.a = 1.0
	shape.visible = true
	var paint: ShaderMaterial = shape.material
	paint.set_shader_parameter("box", box)
	paint.set_shader_parameter("lit", lit)
	paint.set_shader_parameter("dark", dark)
	paint.set_shader_parameter("inward", 1.0 if inward else 0.0)
	var tween := create_tween()
	tween.tween_method(_set_progress.bind(paint), 0.0, 1.0, seconds)
	tween.tween_callback(_give_back.bind(shape))


## 滑った跡を残す。`points` は足元の通った点。
func groove(ground: SandGround, points: PackedVector2Array, zoom := 1.0) -> void:
	if ground == null or points.size() < 2:
		return
	var dark := Color((ground.dust[1] as Color).darkened(DARK_SHADE), GROOVE_ALPHA)
	var lit := Color((ground.dust[0] as Color).lightened(LIT_SHADE), GROOVE_ALPHA)
	var shape := PaintedShape.new(_paint_groove.bind(points, dark, lit, zoom))
	add_child(shape)
	var tween := shape.create_tween()
	tween.tween_interval(GROOVE_SECONDS - GROOVE_FADE)
	tween.tween_property(shape, "modulate:a", 0.0, GROOVE_FADE)
	tween.tween_callback(shape.queue_free)


## 足元 `at` に小山を置く。高さは返した物の `rise`(0〜1)で動かす。
func heap(ground: SandGround, at: Vector2, half_width: float, height: float) -> Heap:
	var made := Heap.new(ground, half_width, height)
	made.position = at
	add_child(made)
	return made


## 残っている跡をすべて消す(次の対局へ持ち越さない)。
func clear() -> void:
	for child in get_children():
		if child is PaintedShape:
			child.queue_free()


func _paint_groove(
	shape: PaintedShape, points: PackedVector2Array, dark: Color, lit: Color, zoom: float
) -> void:
	var ci := shape.get_canvas_item()
	for side: float in [-GROOVE_HALF, GROOVE_HALF]:
		var shift := Vector2(side, 1.0) * zoom
		var rim := Vector2(side - 3.0, -1.0) * zoom
		ShapePaint.polyline(ci, Transform2D(0.0, shift) * points, dark, GROOVE_DARK * zoom, true)
		ShapePaint.polyline(ci, Transform2D(0.0, rim) * points, lit, GROOVE_LIT * zoom, true)


func _take_ripple() -> ColorRect:
	if not _idle.is_empty():
		return _idle.pop_back()
	var made := ColorRect.new()
	made.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var paint := ShaderMaterial.new()
	paint.shader = RIPPLE_SHADER
	made.material = paint
	add_child(made)
	return made


func _give_back(ripple_rect: ColorRect) -> void:
	ripple_rect.visible = false
	_idle.append(ripple_rect)


func _set_progress(value: float, paint: ShaderMaterial) -> void:
	paint.set_shader_parameter("progress", value)
