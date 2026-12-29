class_name SandTap
extends Button
## 押せるものに共通の反応(Architecture.md 10.24節)。面は描かず、乗った量と押した量だけを持つ。
##
## `Button` を継承するのは `disabled`・`pressed`・押下音(`SoundBank.wire_tree()`)をそのまま使うため。
## **`text` は空のままにし、文言は継いだ側が自前で描く**(字の大きさと色を面の役割から決めるため)。

## 乗った量・押した量が変わった(上に立っている物を一緒に動かすため)。
signal felt

const STATES: Array[String] = ["normal", "hover", "pressed", "disabled", "focus", "hover_pressed"]

## 面の外まで押せる幅。指で押しやすい大きさを、面を大きくせずに確保する。
var reach := Vector2.ZERO
var _hover := 0.0
var _press := 0.0
var _hover_tween: Tween
var _press_tween: Tween


## どの状態でも何も描かない面にする。
static func strip_styles(button: Button) -> void:
	button.focus_mode = Control.FOCUS_NONE
	button.flat = true
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var empty := StyleBoxEmpty.new()
	for state in STATES:
		button.add_theme_stylebox_override(state, empty)


func _init() -> void:
	strip_styles(self)
	mouse_entered.connect(_aim_hover.bind(1.0))
	mouse_exited.connect(_aim_hover.bind(0.0))
	button_down.connect(_aim_press.bind(1.0))
	button_up.connect(_aim_press.bind(0.0))
	visibility_changed.connect(_settle)


## 一覧を指で送る・窓を引くなど、押したまま引き始めると、`Button` は押したことを取り消す。離すのを待たずに見た目も戻す。
func _notification(what: int) -> void:
	if what == NOTIFICATION_SCROLL_BEGIN:
		_give_up()


func _has_point(point: Vector2) -> bool:
	return Rect2(-reach, size + reach * 2.0).has_point(point)


## 押したことが取り消された。乗った姿は、一覧を送る指のときだけ戻す(マウスはまだ乗っている)。
func _give_up() -> void:
	_aim_press(0.0)
	if TouchScroll.is_sending():
		_aim_hover(0.0)


func _aim_hover(target: float) -> void:
	if _hover_tween != null and _hover_tween.is_valid():
		_hover_tween.kill()
	if not is_inside_tree() or _hover == target or (disabled and target > 0.0):
		return
	_hover_tween = create_tween()
	_hover_tween.set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	_hover_tween.tween_method(_set_hover, _hover, target, UiPalette.DUR_HOVER)


func _aim_press(target: float) -> void:
	if _press_tween != null and _press_tween.is_valid():
		_press_tween.kill()
	if not is_inside_tree() or _press == target or (disabled and target > 0.0):
		return
	_press_tween = create_tween()
	_press_tween.set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	_press_tween.tween_method(_set_press, _press, target, UiPalette.DUR_PRESS)


## 隠れた間に `mouse_exited` が届かないことがあるため、出し消しのたびに平らへ戻す。
func _settle() -> void:
	if not is_visible_in_tree():
		_hover = 0.0
		_press = 0.0
		felt.emit()


func _set_hover(value: float) -> void:
	_hover = value
	queue_redraw()
	felt.emit()


func _set_press(value: float) -> void:
	_press = value
	queue_redraw()
	felt.emit()
