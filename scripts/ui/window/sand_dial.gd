class_name SandDial
extends Control
## 溝に溜まった砂の端をつかんで動かす目盛り(音量)。右に割合の数字を添える。

signal moved(ratio: float)

const TALL := 14.0
const NUMBER := 62.0
const GRIP := 9.0
const GRIP_TALL := 30.0
const STEP := 0.05

var ratio := 0.0:
	set(value):
		ratio = clampf(value, 0.0, 1.0)
		_groove.ratio = ratio
		queue_redraw()
var _groove := SandGroove.new()
var _grip := PaintedShape.new(_paint_grip)
var _unit := 1.0
var _px := UiPalette.T_BODY
var _held := false


func _init(now: float, px: int, room: float, unit: float) -> void:
	_unit = unit
	_px = px
	_groove.danger = 0.0
	custom_minimum_size = Vector2(room, SandChoice.row())
	size = custom_minimum_size
	_groove.size = Vector2(room - NUMBER * unit, TALL * unit)
	_groove.position.y = (size.y - _groove.size.y) * 0.5
	add_child(_groove)
	add_child(_grip)
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	ratio = now


func _gui_input(event: InputEvent) -> void:
	var press := event as InputEventMouseButton
	if press != null and press.button_index == MOUSE_BUTTON_LEFT:
		_held = press.pressed
		if _held:
			_pull(press.position.x)
		accept_event()
	elif event is InputEventMouseMotion and _held:
		_pull((event as InputEventMouseMotion).position.x)
		accept_event()


func _pull(x: float) -> void:
	var next := snappedf(clampf(x / _groove.size.x, 0.0, 1.0), STEP)
	if is_equal_approx(next, ratio):
		return
	ratio = next
	moved.emit(ratio)


func _draw() -> void:
	var palette := SandPalette.today()
	var foot := Vector2(size.x, size.y * 0.5 + _px * SandWindow.BASELINE)
	var said := "%d%%" % roundi(ratio * 100.0)
	SandText.line(self, said, foot, _px, palette.text, HORIZONTAL_ALIGNMENT_RIGHT)
	_grip.position = Vector2(_groove.size.x * ratio, size.y * 0.5)


## つまみ。溝に差した小さな黒い板。
func _paint_grip(shape: PaintedShape) -> void:
	var palette := SandPalette.today()
	var face := Vector2(GRIP, GRIP_TALL) * _unit
	var plate := Rect2(-face * 0.5, face)
	var ci := shape.get_canvas_item()
	UiKit.fill(ci, UiKit.rr(plate.grow(2.0), 4.0), palette.plate_low)
	UiKit.vgrad(ci, UiKit.rr(plate, 2.0), [[0.0, palette.sand_hi], [1.0, palette.sand_low]], true)
