extends Control
## 紹介PVで画面を触る指(Architecture.md 10.20節)。丸い印を動かし、同じ場所へタッチの入力を送る。
## 札や駒は、遊ぶ人が触ったときと同じ道筋で動く。位置はどれも対局画面の中の点。

const RADIUS := 25.0
const PRESSED_SCALE := 0.80
const FILL_ALPHA := 0.30
const PRESSED_FILL_ALPHA := 0.52
const RIM := 3.0
const EDGE_ALPHA := 0.35
const SHOW_SECONDS := 0.16
const PRESS_SECONDS := 0.09

var at := Vector2.ZERO
## 大きく映している場面で、指の動きを同じだけ大きく見せる倍率。送る入力は割り戻す。
var reach := 1.0
## 画面をどう映しているか(`CanvasLayer.transform`)。入力はこれを通した位置で送る。
var view := Transform2D.IDENTITY

var _port: Viewport
var _down := false
var _from := Vector2.ZERO
var _press := 0.0:
	set(value):
		_press = value
		queue_redraw()


func _init(port: Viewport) -> void:
	_port = port
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	modulate.a = 0.0


func _process(_delta: float) -> void:
	if modulate.a > 0.0:
		queue_redraw()
	if _down:
		_send(InputEventMouseMotion.new())


func appear(where: Vector2) -> void:
	at = where
	create_tween().tween_property(self, "modulate:a", 1.0, SHOW_SECONDS)


func leave() -> void:
	create_tween().tween_property(self, "modulate:a", 0.0, SHOW_SECONDS)


func press() -> void:
	_from = at
	_send(InputEventMouseMotion.new())
	_down = true
	_button()
	create_tween().tween_property(self, "_press", 1.0, PRESS_SECONDS)


func release() -> void:
	_send(InputEventMouseMotion.new())
	_down = false
	_button()
	create_tween().tween_property(self, "_press", 0.0, PRESS_SECONDS)


func glide(to: Vector2, seconds: float, trans := Tween.TRANS_SINE) -> void:
	var tween := create_tween().set_trans(trans).set_ease(Tween.EASE_IN_OUT)
	await tween.tween_property(self, "at", to, seconds).finished


func _button() -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = _down
	_send(event)


func _send(event: InputEventMouse) -> void:
	event.device = InputEvent.DEVICE_ID_EMULATION
	event.button_mask = MOUSE_BUTTON_MASK_LEFT if _down else 0
	event.position = view * (_from + (at - _from) / reach)
	event.global_position = event.position
	_port.push_input(event, true)


func _draw() -> void:
	var radius := RADIUS * lerpf(1.0, PRESSED_SCALE, _press) / view.get_scale().x
	var rim := RIM / view.get_scale().x
	var tone := SandPalette.today()
	var fill := lerpf(FILL_ALPHA, PRESSED_FILL_ALPHA, _press)
	draw_circle(at, radius + rim, Color(tone.plate_low, EDGE_ALPHA), true, -1.0, true)
	draw_circle(at, radius, Color(tone.text, fill), true, -1.0, true)
	draw_circle(at, radius, tone.text, false, rim, true)
