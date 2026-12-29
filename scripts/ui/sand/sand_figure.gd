class_name SandFigure
extends MultiMeshInstance2D
## 砂粒を寄せて作る像(Architecture.md 10.10.4節)。カードの演出に出てくる物(槌・鐘・岩)はすべてこれで見せる。
##
## 粒の計算は頂点シェーダーで済ませるので、動かすときに触るのはこのノードの位置・回転・拡大と
## `gather`(集まる)・`loose`(崩れる)だけ。1体で1回の描画。

const SHADER := preload("res://resources/shaders/sand/figure.gdshader")
## 升目に対する粒の大きさ。隣と少し重ねて、面として読ませる。
const COVER := 1.35
const SIZE_SCATTER := 0.22
const RIM_SHADE := 0.50
const BODY_SCATTER := 0.55
const HOLLOW_SHADE := 0.30
const LIT_SHADE := 0.20
const LOW_SHADE := 0.20

const WARM_KEY := "sand_figure_warm"
const WARM_CARD := "sand"
const WARM_SIDE := 32
const WARM_GRAINS := 8

## 0で散っていて、1で像になる。
var gather := 1.0:
	set(value):
		gather = value
		_paint.set_shader_parameter("gather", value)
## 0で像のまま、1で崩れきる。
var loose := 0.0:
	set(value):
		loose = value
		visible = value < 1.0
		_paint.set_shader_parameter("loose", value)

var _paint := ShaderMaterial.new()


## `side` は像の高さ。`pivot` は像のどこを原点にするか(像の中心から、高さを1とした位置)。
## `reach` は集まる前に散っている広さ、`source` は粒が来る所(像の原点から)。
static func make(
	shape: SandShape, side: float, colors: Array, pivot: Vector2, source: Vector2, reach: float
) -> SandFigure:
	var made := SandFigure.new()
	made._fill(shape, side, colors, pivot, source, reach)
	return made


## 像と柱のシェーダーのコンパイルを、画面の裏で1度描いて済ませる(`Main.warm_up()`)。
## 対局の最中に初めて描くと、そのコマが止まるため。
static func warm() -> void:
	StillBaker.render(
		WARM_KEY,
		Vector2i(WARM_SIDE, WARM_SIDE),
		func() -> Control:
			var colors := [Color.WHITE, Color.WHITE, Color.WHITE]
			var shape := SandShape.of(CardLibrary.find_by_id(WARM_CARD), SandShape.COARSE)
			var held := Control.new()
			held.add_child(make(shape, WARM_SIDE, colors, Vector2.ZERO, Vector2.ZERO, 0.0))
			held.add_child(SandWhirl.make(WARM_GRAINS, colors, WARM_SIDE, Vector2.ONE, 1.0))
			return held
	)
	await StillBaker.finish()


func _init() -> void:
	_paint.shader = SHADER
	material = _paint


## 崩れるときに流れる向き(画面の上の向き)と落ちる量。
func blow_toward(wind: Vector2, fall: float) -> void:
	_paint.set_shader_parameter("blow", wind.rotated(-rotation))
	_paint.set_shader_parameter("fall", fall)


func _fill(
	shape: SandShape, side: float, colors: Array, pivot: Vector2, source: Vector2, reach: float
) -> void:
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	var mesh := MultiMesh.new()
	mesh.transform_format = MultiMesh.TRANSFORM_2D
	mesh.use_colors = true
	mesh.use_custom_data = true
	mesh.mesh = quad
	mesh.instance_count = shape.points.size()
	var random := RandomNumberGenerator.new()
	random.seed = shape.points.size()
	var grain := side / shape.cells * COVER
	for i in shape.points.size():
		var at := (shape.points[i] - pivot) * side
		var from := source + Vector2(random.randfn(), random.randfn()) * reach - at
		var px := grain * random.randf_range(1.0 - SIZE_SCATTER, 1.0 + SIZE_SCATTER)
		mesh.set_instance_transform_2d(i, Transform2D(0.0, at))
		mesh.set_instance_color(i, _color(shape.tones[i], colors, random))
		mesh.set_instance_custom_data(i, Color(from.x, from.y, random.randf(), px))
	multimesh = mesh


func _color(tone: int, colors: Array, random: RandomNumberGenerator) -> Color:
	var body: Color = (colors[1] as Color).lerp(colors[2], random.randf() * BODY_SCATTER)
	match tone:
		SandShape.Tone.RIM:
			return (colors[2] as Color).darkened(RIM_SHADE)
		SandShape.Tone.HOLLOW:
			return (colors[2] as Color).darkened(HOLLOW_SHADE * random.randf_range(0.8, 1.2))
		SandShape.Tone.LIT:
			return (colors[0] as Color).lightened(LIT_SHADE)
		SandShape.Tone.SHADE:
			return body.darkened(LOW_SHADE)
	return body
