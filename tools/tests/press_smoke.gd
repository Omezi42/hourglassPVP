extends SceneTree
## 板を押し込む検査(`home_press_smoke.gd` / `choice_press_smoke.gd`)の土台。画面を縦横で置き、
## 横はマウス、縦は指で押す。

const SAVE := "user://press_smoke_decks.json"
const LIMIT_MSEC := 3000
## 揺れが収まるのを待つ時間を縮める。動きは細かい刻みで進むので、結果は変わらない。
const HURRY := 6.0
const NEARLY := 0.9
const SAME := 0.01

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
