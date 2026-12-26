extends SceneTree
## 板を押し込む検査(`home` / `choice` / `puzzle` / `room` / `go` / `send` の `*_press_smoke.gd`)の土台。画面を縦横で置き、
## 横はマウス、縦は指で押す。

const SAVE := "user://press_smoke_decks.json"
const LIMIT_MSEC := 3000
## 揺れが収まるのを待つ時間を縮める。動きは細かい刻みで進むので、結果は変わらない。
const HURRY := 6.0
const NEARLY := 0.9
const SAME := 0.01
const LEFT := Vector2(0.25, 0.5)
const RIGHT := Vector2(0.75, 0.5)
## 上は器と隣の板の間、下は砂。
const OUTSIDE := Vector2(0.5, -0.6)

## 画面より先に部品を読む(画面から読み始めると、終了のときに Godot が落ちる)。
var _parts := SandWord
var _stage: SubViewport
var _portrait := false
var _problems: Array[String] = []


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	_stage = SubViewport.new()
	root.add_child(_stage)
	CardDeckSave.save_path = SAVE
	Engine.time_scale = HURRY
	for portrait: bool in [false, true]:
		_portrait = portrait
		ScreenOrientation.force_portrait_for_test(portrait)
		_stage.size = ScreenOrientation.base_size()
		await _check()
	ScreenOrientation.force_portrait_for_test(false)
	for line in _problems:
		print(line)
	print("press smoke passed" if _problems.is_empty() else "press smoke FAILED")
	quit()


## 継ぐ側が、いまの向きの画面を置いて確かめる。
func _check() -> void:
	pass


## `rest` に置いた板を押し込み、傾き・砂・やめる・1回だけ進むことを確かめる。`heaps` は砂が盛り上がるはずか。
func _check_plank(plank: SinkSlab, rest: Rect2, heaps: bool) -> void:
	var what := plank.label
	var fired := [0]
	var count := func() -> void: fired[0] += 1
	plank.pressed.connect(count)
	_button(rest, LEFT, true)
	await _until(func() -> bool: return plank._sink.share() > NEARLY, what + "が、押しても沈まない")
	_expect(plank.rotation < 0.0, what + "の左を押しても、左が深く沈まない")
	_expect((_pushed(plank) > 0.0) == heaps, what + "の、砂の盛り上がりが違う")
	_move(rest, RIGHT)
	await _until(func() -> bool: return plank.rotation > 0.0, what + "の傾きが指に付いてこない")
	_move(rest, OUTSIDE)
	await _until(
		func() -> bool: return plank._sink.share() < 1.0 - NEARLY, what + "が、外へずらしても浮き上がらない"
	)
	_button(rest, OUTSIDE, false)
	await _until(_is_flat.bind(plank, rest), what + "をやめた後、平らに戻らない")
	_expect(fired[0] == 0, what + "の外で離したのに進む")
	_button(rest, LEFT, true)
	await process_frame
	_button(rest, LEFT, false)
	_expect(fired[0] == 1, "%sを短く押して離しても、1回だけ進まない(%d回)" % [what, fired[0]])
	await _until(_is_flat.bind(plank, rest), what + "を離した後、平らに戻らない")
	_expect(_pushed(plank) == 0.0, what + "を離した後、砂が盛り上がったまま")
	plank.pressed.disconnect(count)


func _pushed(plank: SinkSlab) -> float:
	var heap: Vector2 = plank.sand._heaps.get(plank, Vector2.ZERO)
	return heap.y


func _is_flat(plank: SinkSlab, rest: Rect2) -> bool:
	return not plank.is_processing() and plank.position == rest.position and plank.rotation == 0.0


func _expect(right: bool, problem: String) -> void:
	if not right:
		_problems.append("%s: %s" % ["portrait" if _portrait else "landscape", problem])


## ほかの検査と同時に回して重いときも落ちないよう、秒数ではなく起きたことを待つ。
func _until(done: Callable, problem: String) -> void:
	var limit := Time.get_ticks_msec() + LIMIT_MSEC
	while not done.call() and Time.get_ticks_msec() < limit:
		await process_frame
	_expect(done.call(), problem)


## `at` は `box` の中の割合の位置。
func _button(box: Rect2, at: Vector2, pressed: bool) -> void:
	var button := InputEventMouseButton.new()
	button.button_index = MOUSE_BUTTON_LEFT
	button.pressed = pressed
	_send(button, box, at)


func _move(box: Rect2, at: Vector2) -> void:
	var motion := InputEventMouseMotion.new()
	motion.button_mask = MOUSE_BUTTON_MASK_LEFT
	_send(motion, box, at)


func _send(event: InputEventMouse, box: Rect2, at: Vector2) -> void:
	event.position = box.position + box.size * at
	event.global_position = event.position
	if _portrait:
		event.device = InputEvent.DEVICE_ID_EMULATION
	_stage.push_input(event, true)


## 指1本の触れる・離す。本物と同じ順(タッチから作られたマウス → タッチ)で流す。
func _finger(at: Vector2, pressed: bool) -> void:
	var button := InputEventMouseButton.new()
	button.button_index = MOUSE_BUTTON_LEFT
	button.pressed = pressed
	button.device = InputEvent.DEVICE_ID_EMULATION
	button.position = at
	button.global_position = at
	_stage.push_input(button, true)
	var touch := InputEventScreenTouch.new()
	touch.pressed = pressed
	touch.position = at
	_stage.push_input(touch, true)


func _drag(at: Vector2, by: Vector2) -> void:
	var motion := InputEventMouseMotion.new()
	motion.device = InputEvent.DEVICE_ID_EMULATION
	motion.button_mask = MOUSE_BUTTON_MASK_LEFT
	motion.position = at
	motion.global_position = at
	motion.relative = by
	_stage.push_input(motion, true)
	var drag := InputEventScreenDrag.new()
	drag.position = at
	drag.relative = by
	drag.velocity = by
	_stage.push_input(drag, true)
