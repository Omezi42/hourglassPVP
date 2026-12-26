extends "res://tools/tests/press_smoke.gd"
## 一覧の行を押したまま指で送ると、押した姿も乗った姿も戻り、離しても押したことにならない(`SandTap`)。
## マウスで押す操作と、押したまま引く操作(回す器・払う砂)は変えない。

const ROOM := 400.0
const ROW := 80.0
const ROWS := 12
const SEEN := 300.0
## 指の1コマぶんの動きと回数。1つ目は行の外まで、2つ目は一覧の端の先まで送る。
const SEND := Vector2(0.0, -12.0)
const SHORT := 6
const LONG := 90

var _fired := 0


func _check() -> void:
	var scroll := ScrollContainer.new()
	var rows := VBoxContainer.new()
	scroll.size = Vector2(ROOM, SEEN)
	scroll.add_child(rows)
	_stage.add_child(scroll)
	TouchScroll.enable(scroll)
	var taps: Array[SandTap] = []
	for i in ROWS:
		var tap := SandTap.new()
		tap.custom_minimum_size = Vector2(ROOM, ROW)
		tap.pressed.connect(func() -> void: _fired += 1)
		rows.add_child(tap)
		taps.append(tap)
	await process_frame
	await process_frame
	await _check_sent(scroll, taps, SHORT)
	await _check_sent(scroll, taps, LONG)
	await _check_mouse(scroll, taps[1])
	scroll.queue_free()
	await process_frame
	await _check_pulled()


func _check_sent(scroll: ScrollContainer, taps: Array[SandTap], frames: int) -> void:
	scroll.scroll_vertical = 0
	await process_frame
	_fired = 0
	var at := taps[1].get_global_rect().get_center()
	_finger(at, true)
	await _until(func() -> bool: return taps[1]._press == 1.0, "指で押しても、行が沈まない(送った後の最初の1回を含む)")
	for i in frames:
		_drag(at + SEND * (i + 1), SEND)
		await process_frame
	await _until(_is_flat_row.bind(taps), "%dコマ送っているあいだ、行が押した姿か乗った姿のまま" % frames)
	_finger(at + SEND * frames, false)
	await _until(_is_flat_row.bind(taps), "%dコマ送って離した後、行が押した姿か乗った姿のまま" % frames)
	_expect(scroll.scroll_vertical > 0, "行の上から一覧を送れない")
	_expect(_fired == 0, "一覧を送っただけで、行を押したことになる")
	await create_timer(1.0).timeout


## マウスは、乗る・押す・離すのどれも今までどおり。
func _check_mouse(scroll: ScrollContainer, tap: SandTap) -> void:
	scroll.scroll_vertical = 0
	await process_frame
	_fired = 0
	var at := tap.get_global_rect().get_center()
	_mouse(at, null)
	await _until(func() -> bool: return tap._hover == 1.0, "マウスで乗っても、行が浮かない")
	_mouse(at, true)
	await _until(func() -> bool: return tap._press == 1.0, "マウスで押しても、行が沈まない")
	_mouse(at, false)
	await _until(func() -> bool: return tap._press == 0.0, "マウスを離しても、行が沈んだまま")
	_expect(_fired == 1, "マウスで押しても、1回だけ進まない(%d回)" % _fired)
	_expect(tap._hover == 1.0, "マウスが乗ったままなのに、行が乗った姿でなくなる")


## 引き始めたら押したことは取り消すが、乗っているマウスはそのまま。払っている砂の山は、離すまでへこんだまま。
func _check_pulled() -> void:
	var pile := DigPile.new(CardLibrary.sorted_by_cost()[0], false)
	for tap: SandTap in [SandTap.new(), pile]:
		tap.size = Vector2(ROOM, ROW)
		_stage.add_child(tap)
		tap._set_hover(1.0)
		tap._set_press(1.0)
		tap.notification(Control.NOTIFICATION_SCROLL_BEGIN)
		await create_timer(1.0).timeout
		_expect(tap._press == (1.0 if tap == pile else 0.0), "引き始めたときの、押した姿が違う")
		_expect(tap._hover == 1.0, "引き始めると、マウスが乗ったままなのに乗った姿でなくなる")
		tap.queue_free()
	await process_frame


static func _is_flat_row(taps: Array[SandTap]) -> bool:
	return taps.all(func(tap: SandTap) -> bool: return tap._press == 0.0 and tap._hover == 0.0)


func _mouse(at: Vector2, pressed: Variant) -> void:
	var event: InputEventMouse = InputEventMouseMotion.new()
	if pressed != null:
		var button := InputEventMouseButton.new()
		button.button_index = MOUSE_BUTTON_LEFT
		button.pressed = pressed
		event = button
	event.position = at
	event.global_position = at
	_stage.push_input(event, true)
