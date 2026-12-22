class_name SandWhirl
extends MultiMeshInstance2D
## 渦を巻く砂の柱(Architecture.md 10.10.4節)。原点は柱の足元。

const SHADER := preload("res://resources/shaders/sand/whirl.gdshader")
const RADIUS_SCATTER := Vector2(0.72, 1.16)
const SIZE_SCATTER := Vector2(0.7, 1.5)

var _paint := ShaderMaterial.new()


static func make(count: int, colors: Array, height: float, waist: Vector2, px: float) -> SandWhirl:
	var made := SandWhirl.new()
	made._fill(count, colors, px)
	made._paint.set_shader_parameter("height", height)
	made._paint.set_shader_parameter("waist", waist)
	return made


func _init() -> void:
	_paint.shader = SHADER
	material = _paint


## `rise` は柱の伸び、`fade` は濃さ、`clock` は回っている秒数。
func turn(clock: float, rise: float, fade: float) -> void:
	_paint.set_shader_parameter("clock", clock)
	_paint.set_shader_parameter("rise", rise)
	_paint.set_shader_parameter("fade", fade)


func _fill(count: int, colors: Array, px: float) -> void:
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	var mesh := MultiMesh.new()
	mesh.transform_format = MultiMesh.TRANSFORM_2D
	mesh.use_colors = true
	mesh.use_custom_data = true
	mesh.mesh = quad
	mesh.instance_count = count
	var random := RandomNumberGenerator.new()
	random.seed = count
	for i in count:
		var radius := random.randf_range(RADIUS_SCATTER.x, RADIUS_SCATTER.y)
		var size := px * random.randf_range(SIZE_SCATTER.x, SIZE_SCATTER.y)
		mesh.set_instance_transform_2d(i, Transform2D.IDENTITY)
		mesh.set_instance_color(i, colors[i % colors.size()])
		mesh.set_instance_custom_data(i, Color(random.randf(), random.randf(), radius, size))
	multimesh = mesh
