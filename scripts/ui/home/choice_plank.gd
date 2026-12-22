class_name ChoicePlank
extends SandSlab
## 選ぶ画面の板1枚(GameDesign.md 9章)。上に立つ器が、選ぶ相手や遊びの違いを見せる。押すと器ごと沈む。

const FOOT_SHADOW := Vector2(0.36, 0.036)
const FOOT_SHADOW_ALPHA := 0.7
const HALF := 0.5
## 板の上の面の、奥行きの中ほど。
const FOOT_LIFT := 5.0
const FLAG_INSET := 16.0

var _vessels: Array[HourglassVessel] = []
var _feet := Control.new()
var _mark := NextMark.new()
var _height := 0.0


static func make_plank(title: String) -> ChoicePlank:
	var plank := ChoicePlank.new()
	plank.kind = Kind.MAIN
	plank.label = title
	plank.note_below = true
	plank.tracking = 2.0
	return plank


func _init() -> void:
	super()
	_feet.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_feet.draw.connect(_draw_shadows)
	add_child(_feet)
	add_child(_mark)
	felt.connect(func() -> void: _feet.position.y = lift())


## 上に立てる器。`share` は上の部屋に残っている砂の割合。
func add_vessel(share := HALF) -> void:
	var vessel := HourglassVessel.new()
	vessel.set_meta(&"share", share)
	_vessels.append(vessel)
	_feet.add_child(vessel)


## `foot_x` は器の足元の中央(板の左端から)。2つ立てるときは左右へ並べる。
func stand(keys: Array[String], foot_x: float, height: float) -> void:
	_height = height
	var step := height * 0.72
	for i in _vessels.size():
		var vessel := _vessels[i]
		vessel.visible = i < keys.size() and height > 0.0
		if not vessel.visible:
			continue
		var x := foot_x + (i - (_vessels.size() - 1) * 0.5) * step
		vessel.position = Vector2(x, -FOOT_LIFT)
		vessel.show_form(keys[i], height, height * ScreenOrientation.pixel_scale())
		var share: float = vessel.get_meta(&"share")
		vessel.pour(share, 1.0 - share, 0.0, 1.0)
	_feet.queue_redraw()


func point_here(on: bool, px: int) -> void:
	if on:
		# 札は板の面へ垂らす(上には器が立っている)。
		var drop := px * NextMark.FLAG_HALF * 2.0
		_mark.hang(Vector2.ZERO, size.x, Vector2(size.x - FLAG_INSET, drop), px)
	else:
		_mark.take_down()


func _draw_shadows() -> void:
	for vessel in _vessels:
		if vessel.visible:
			var dark := Color(0.0, 0.0, 0.0, FOOT_SHADOW_ALPHA)
			UiKit.glow(_feet.get_canvas_item(), vessel.position, FOOT_SHADOW * _height, dark)
