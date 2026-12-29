class_name SandFoot
extends ColorRect
## 砂に立つ物の足元(Architecture.md 10.24節)。日と反対の側へ落ちる影・裾に吹き寄せた砂・盛り上がった山の、どれか1枚。
##
## 地形の側へは描かず、器ごとの小さな矩形で描く。駒が動くたびに全画面を描き直さないため。

enum Part {
	## 器より奥に敷く。
	SHADOW,
	## 器の手前に重ねる。
	DRIFT,
	## 物を埋めた砂の山(パックの開封)。
	PILE,
}

const SHADER := preload("res://resources/shaders/sand/foot.gdshader")
## 器の高さに対する、中心のずれ・半幅・盛り上がり。
const SHIFT := 0.04
const HALF_WIDTH := 0.44
const RISE := 0.075
const PILE_RISE := 0.40
## 半幅と盛り上がりから、描く矩形を決める余白。
const LEFT := 1.1
const WIDTH := 2.7
const ABOVE := 2.2
const BELOW := 2.4
const PAD := 3.0

## 砂の寄り具合(0 = 平ら、1 = 寄りきった)。
var grow := 1.0:
	set(value):
		if grow != value:
			grow = value
			_shape()

var _paint := ShaderMaterial.new()
var _rise := RISE
var _at := Vector2.ZERO
var _height := 0.0


func _init(part: Part) -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_paint.shader = SHADER
	_paint.set_shader_parameter("part", part)
	_rise = PILE_RISE if part == Part.PILE else RISE
	material = _paint


## `on_screen` は足元の画面の上の位置、`foot` は親の中の位置、`height` は画面の上の器の高さ。
func settle(
	ground: SandGround, on_screen: Vector2, foot: Vector2, height: float, zoom: float
) -> void:
	_at = on_screen
	_height = height
	var area := _area()
	position = foot + (area.position - on_screen) / zoom
	size = area.size / zoom
	for key: String in ground.values:
		_paint.set_shader_parameter(key, ground.values[key])
	_paint.set_shader_parameter("seed", fposmod(on_screen.x * 0.37, 11.0))
	slide(on_screen)


## 足元の画面の上の位置だけを変える(送られている一覧)。
func slide(on_screen: Vector2) -> void:
	_at = on_screen
	var area := _area()
	_paint.set_shader_parameter(
		"box", Vector4(area.position.x, area.position.y, area.size.x, area.size.y)
	)
	_shape()


func _area() -> Rect2:
	var half := _height * HALF_WIDTH
	var rise := _height * _rise
	var center := _at + Vector2(_height * SHIFT, 0.0)
	return Rect2(
		center - Vector2(half * LEFT, rise * ABOVE + PAD),
		Vector2(half * WIDTH, rise * (ABOVE + BELOW) + PAD * 2.0)
	)


func _shape() -> void:
	var one := Vector4(_at.x + _height * SHIFT, _at.y, _height * HALF_WIDTH, _height * _rise * grow)
	_paint.set_shader_parameter("one", one)
