extends SceneTree
## 本物のホームの板「対戦する」を押し込み、沈む・傾きが付いてくる・外へずらすとやめる・離すと1回だけ進む・
## 途中で隠れたり押せなくなったりしても平らに戻ることを、縦横で確かめる(横はマウス、縦は指)。

const SAVE := "user://home_press_decks.json"
const LIMIT_MSEC := 3000
## 板の中の割合の位置。字の上・右の端の近く・板の外。
const LEFT := Vector2(0.16, 0.5)
const RIGHT := Vector2(0.9, 0.5)
const OUTSIDE := Vector2(0.4, -1.3)
const NEARLY := 0.9
const SAME := 0.01

## `HomeScreen` より先に部品を読む(`HomeScreen` から読み始めると、終了のときに Godot が落ちる)。
var _parts := SandWord
var _stage: SubViewport
var _home: HomeScreen
var _plank: HomePlank
var _portrait := false
var _started := 0
var _problems: Array[String] = []


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	_stage = SubViewport.new()
	root.add_child(_stage)
	CardDeckSave.save_path = SAVE
	for portrait: bool in [false, true]:
		_portrait = portrait
		ScreenOrientation.force_portrait_for_test(portrait)
		_stage.size = ScreenOrientation.base_size()
		_home = HomeScreen.new()
		_stage.add_child(_home)
		_home.settle()
		_plank = _home._plank
		_home.battle_requested.connect(func() -> void: _started += 1)
		await process_frame
		await _check_follow()
		await _check_fire()
		await _check_cut_short()
		_home.queue_free()
		await process_frame
	ScreenOrientation.force_portrait_for_test(false)
	for line in _problems:
		print(line)
	print("home press passed" if _problems.is_empty() else "home press FAILED")
	quit()


func _check_follow() -> void:
	_started = 0
	var glass := _home._glass.position.y
	_button(LEFT, true)
	await _until(func() -> bool: return _plank._sink.share() > NEARLY, "押しても沈まない")
	_expect(_plank.rotation < 0.0, "左を押しても、左が深く沈まない")
	_expect(_home._glass.position.y > glass, "上に立つ砂時計が、板と一緒に沈まない")
	_move(RIGHT)
	await _until(func() -> bool: return _plank.rotation > 0.0, "傾きが指に付いてこない")
	_move(OUTSIDE)
	await _until(func() -> bool: return _plank._sink.share() < 1.0 - NEARLY, "外へずらしても浮き上がらない")
	_button(OUTSIDE, false)
	await _until(_is_flat, "やめた後、平らに戻らない")
	_expect(_started == 0, "外で離したのに始まる")
	_expect(absf(_home._glass.position.y - glass) < SAME, "やめた後、砂時計が元の高さへ戻らない")


func _check_fire() -> void:
	_started = 0
	_button(LEFT, true)
	await process_frame
	_button(LEFT, false)
	_expect(_started == 1, "短く押して離しても、1回だけ始まらない(%d回)" % _started)
	await _until(_is_flat, "離した後、平らに戻らない")
	_expect(_plank.reach == Vector2.ZERO, "離した後も、押せる範囲が広いまま")


func _check_cut_short() -> void:
	_started = 0
	_button(LEFT, true)
	await _until(func() -> bool: return _plank._sink.share() > NEARLY, "2度目に押しても沈まない")
	_home.visible = false
	_expect(_is_flat(), "隠れても平らに戻らない")
	_home.visible = true
	_button(LEFT, false)
	_started = 0
	_button(LEFT, true)
	await _until(func() -> bool: return _plank._sink.share() > NEARLY, "隠れた後に押しても沈まない")
	_plank.disabled = true
	await _until(_is_flat, "押せなくなっても平らに戻らない")
	_button(LEFT, false)
	_expect(_started == 0, "押せなくなったのに始まる")
	_plank.disabled = false


func _is_flat() -> bool:
	var rest := _home._layout.plank.position
	return not _plank.is_processing() and _plank.position == rest and _plank.rotation == 0.0


func _expect(right: bool, problem: String) -> void:
	if not right:
		_problems.append("%s: %s" % ["portrait" if _portrait else "landscape", problem])


## ほかの検査と同時に回して重いときも落ちないよう、秒数ではなく起きたことを待つ。
func _until(done: Callable, problem: String) -> void:
	var limit := Time.get_ticks_msec() + LIMIT_MSEC
	while not done.call() and Time.get_ticks_msec() < limit:
		await process_frame
	_expect(done.call(), problem)


func _button(at: Vector2, pressed: bool) -> void:
	var button := InputEventMouseButton.new()
	button.button_index = MOUSE_BUTTON_LEFT
	button.pressed = pressed
	_send(button, at)


func _move(at: Vector2) -> void:
	var motion := InputEventMouseMotion.new()
	motion.button_mask = MOUSE_BUTTON_MASK_LEFT
	_send(motion, at)


func _send(event: InputEventMouse, at: Vector2) -> void:
	var box := _home._layout.plank
	event.position = box.position + box.size * at
	event.global_position = event.position
	if _portrait:
		event.device = InputEvent.DEVICE_ID_EMULATION
	_stage.push_input(event, true)
