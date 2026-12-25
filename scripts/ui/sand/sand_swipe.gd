class_name SandSwipe
extends RefCounted
## 横に払って送る操作(GameDesign.md 9章「操作」)。指を右へ払うと前へ、左へ払うと次へ送る。

const REACH := 60.0

## マウスのホイールでも送るか。
var wheel := false
var _from := NAN


func _init(by_wheel := false) -> void:
	wheel = by_wheel


## 送る向き(-1 = 前 / 1 = 次)。送らない入力なら 0。
func feed(event: InputEvent) -> int:
	var button := event as InputEventMouseButton
	if button == null:
		return 0
	if button.button_index == MOUSE_BUTTON_LEFT:
		return _drag(button)
	return notch(button) if wheel else 0


## ホイールの1目盛りぶんの向き。ほかの入力なら 0。
static func notch(event: InputEvent) -> int:
	var button := event as InputEventMouseButton
	if button == null or not button.pressed:
		return 0
	if button.button_index == MOUSE_BUTTON_WHEEL_DOWN:
		return 1
	return -1 if button.button_index == MOUSE_BUTTON_WHEEL_UP else 0


func _drag(button: InputEventMouseButton) -> int:
	var moved := button.position.x - _from
	_from = button.position.x if button.pressed else NAN
	if button.pressed or is_nan(moved) or absf(moved) < REACH:
		return 0
	return -1 if moved > 0.0 else 1
