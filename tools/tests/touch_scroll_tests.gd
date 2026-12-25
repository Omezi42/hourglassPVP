extends RefCounted
## `TouchScroll`: ボタンの上からでも指で一覧を動かせ、動かした指を離しても押した扱いにならない。
## 離すと流れ、流れを止めた指は押した扱いにならず、端の先では重く付いてきて戻る。ホイールは行き先へ追い付く。
## 入力は本物と同じ順(タッチから作られたマウス → タッチ)で画面へ流す。

const ROW_HEIGHT := 80.0
const ROWS := 20
const VIEW := Vector2(300, 400)
const LIMIT_MSEC := 3000

var _pressed := 0


func run(assert_true: Callable, root: Window) -> void:
	# ヘッドレスの窓は64px四方で、縮めて映した画面の外を押した入力は捨てられる。基準の大きさへ戻す。
	var window_size := root.size
	root.size = Vector2i(
		ProjectSettings.get_setting("display/window/size/viewport_width"),
		ProjectSettings.get_setting("display/window/size/viewport_height")
	)
	var scroll := ScrollContainer.new()
	scroll.size = VIEW
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	TouchScroll.enable(scroll)
	var rows := VBoxContainer.new()
	# 流れて止まる位置はコマの長さで変わる。どこで止まっても行を押せるよう、すき間を空けない。
	rows.add_theme_constant_override("separation", 0)
	scroll.add_child(rows)
	root.add_child(scroll)
	for i in ROWS:
		var button := Button.new()
		button.custom_minimum_size = Vector2(VIEW.x, ROW_HEIGHT)
		button.pressed.connect(func() -> void: _pressed += 1)
		rows.add_child(button)
	await root.get_tree().process_frame
	await root.get_tree().process_frame

	var start := Vector2(150, 300)
	_touch(root, start, true)
	for step in 10:
		_drag(root, start + Vector2(0, -20 * (step + 1)), Vector2(0, -20))
	_touch(root, start + Vector2(0, -200), false)
	assert_true.call(
		scroll.scroll_vertical >= 190, "TouchScroll: dragging over a button scrolls the list"
	)
	assert_true.call(
		_pressed == 0, "TouchScroll: releasing after a scroll does not press the button"
	)

	_touch(root, start, true)
	_touch(root, start, false)
	assert_true.call(_pressed == 1, "TouchScroll: a plain tap still presses the button")

	await _test_glide(assert_true, root, scroll)
	await _test_edge(assert_true, root, scroll, rows)
	await _test_wheel(assert_true, root, scroll)
	scroll.queue_free()
	await _test_nested(assert_true, root)
	root.size = window_size


func _test_glide(assert_true: Callable, root: Window, scroll: ScrollContainer) -> void:
	_pressed = 0
	scroll.scroll_vertical = 100
	var start := Vector2(150, 300)
	_touch(root, start, true)
	for step in 4:
		_drag(root, start - Vector2(0, 20 * (step + 1)), Vector2(0, -20), Vector2(0, -1500))
	_touch(root, start - Vector2(0, 80), false)
	var released := scroll.scroll_vertical
	await _frames(root, 4)
	assert_true.call(scroll.scroll_vertical > released, "TouchScroll: the list keeps flowing")
	_touch(root, start, true)
	var caught := scroll.scroll_vertical
	await _frames(root, 4)
	_touch(root, start, false)
	assert_true.call(scroll.scroll_vertical == caught, "TouchScroll: touching stops the flow")
	assert_true.call(_pressed == 0, "TouchScroll: the finger that stops the flow does not press")
	await _frames(root, 2)
	_touch(root, start, true)
	_touch(root, start, false)
	assert_true.call(_pressed == 1, "TouchScroll: the next tap presses again")


func _test_edge(
	assert_true: Callable, root: Window, scroll: ScrollContainer, rows: Control
) -> void:
	scroll.scroll_vertical = 0
	await _frames(root, 2)
	var start := Vector2(150, 100)
	_touch(root, start, true)
	for step in 10:
		_drag(root, start + Vector2(0, 20 * (step + 1)), Vector2(0, 20))
	var out := rows.position.y
	assert_true.call(out > 20.0 and out < 120.0, "TouchScroll: the edge follows with weight")
	_touch(root, start + Vector2(0, 200), false)
	await _wait(root, func() -> bool: return is_zero_approx(rows.position.y))
	assert_true.call(is_zero_approx(rows.position.y), "TouchScroll: the edge comes back")


func _test_wheel(assert_true: Callable, root: Window, scroll: ScrollContainer) -> void:
	scroll.scroll_vertical = 0
	await _frames(root, 2)
	for pressed: bool in [true, false]:
		var turn := InputEventMouseButton.new()
		turn.button_index = MOUSE_BUTTON_WHEEL_DOWN
		turn.pressed = pressed
		turn.factor = 1.0
		turn.position = Vector2(150, 200)
		turn.global_position = turn.position
		root.push_input(turn)
	var goal := roundi(VIEW.y * TouchScroll.NOTCH)
	assert_true.call(scroll.scroll_vertical < goal, "TouchScroll: the wheel does not jump")
	await _wait(root, func() -> bool: return scroll.scroll_vertical == goal)
	assert_true.call(
		scroll.scroll_vertical == goal, "TouchScroll: the wheel arrives one notch away"
	)


## 一覧の中の一覧は、内側が端へ着くまで外側を動かさない。
func _test_nested(assert_true: Callable, root: Window) -> void:
	var lists: Array[ScrollContainer] = []
	for i in 2:
		var scroll := ScrollContainer.new()
		scroll.size = VIEW
		scroll.custom_minimum_size = VIEW
		TouchScroll.enable(scroll)
		lists.append(scroll)
	var body := VBoxContainer.new()
	lists[0].add_child(body)
	body.add_child(lists[1])
	var rest := Control.new()
	rest.custom_minimum_size = VIEW
	body.add_child(rest)
	var inside := Control.new()
	inside.custom_minimum_size = VIEW + Vector2(0.0, 100.0)
	lists[1].add_child(inside)
	root.add_child(lists[0])
	await _frames(root, 2)
	for expected: Vector2i in [Vector2i(0, 60), Vector2i(0, 100), Vector2i(60, 100)]:
		_touch(root, Vector2(150, 300), true)
		_drag(root, Vector2(150, 240), Vector2(0, -60))
		var at := Vector2i(lists[0].scroll_vertical, lists[1].scroll_vertical)
		assert_true.call(at == expected, "TouchScroll: one list moves at a time %s" % at)
		_touch(root, Vector2(150, 240), false)
		await _frames(root, 40)
	lists[0].queue_free()


func _frames(root: Window, count: int) -> void:
	for i in count:
		await root.get_tree().process_frame


func _wait(root: Window, done: Callable) -> void:
	var limit := Time.get_ticks_msec() + LIMIT_MSEC
	while not done.call() and Time.get_ticks_msec() < limit:
		await root.get_tree().process_frame


func _touch(root: Window, at: Vector2, pressed: bool) -> void:
	var mouse := InputEventMouseButton.new()
	mouse.device = InputEvent.DEVICE_ID_EMULATION
	mouse.button_index = MOUSE_BUTTON_LEFT
	mouse.pressed = pressed
	mouse.position = at
	mouse.global_position = at
	if pressed:
		mouse.button_mask = MOUSE_BUTTON_MASK_LEFT
	root.push_input(mouse)
	var touch := InputEventScreenTouch.new()
	touch.pressed = pressed
	touch.position = at
	root.push_input(touch)


func _drag(root: Window, at: Vector2, relative: Vector2, velocity := Vector2.ZERO) -> void:
	var motion := InputEventMouseMotion.new()
	motion.device = InputEvent.DEVICE_ID_EMULATION
	motion.button_mask = MOUSE_BUTTON_MASK_LEFT
	motion.position = at
	motion.global_position = at
	motion.relative = relative
	root.push_input(motion)
	var drag := InputEventScreenDrag.new()
	drag.position = at
	drag.relative = relative
	drag.velocity = velocity
	root.push_input(drag)
