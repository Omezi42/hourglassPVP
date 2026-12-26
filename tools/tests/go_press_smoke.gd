extends "res://tools/tests/press_smoke.gd"
## 板に嵌まった砂色の面(`SandGo`)を、本物の画面で押し込む。関門と今週の主の「挑む」・デッキ編集の「保存する」・
## 窓の「受け取る」。

const ROOM := 400.0
const ROW_TALL := 90.0
const ROWS := 8
## 一覧を送る指の動き(1コマぶん)と回数。
const SEND := Vector2(0.0, -12.0)
const SENDS := 6


func _check() -> void:
	SoloProgress.reset_for_test()
	for screen: ChallengeScreen in [GateScreen.new(), WeeklyBossScreen.new()]:
		await _check_challenge(screen)
	await _check_editor()
	await _check_claims()


func _check_challenge(screen: ChallengeScreen) -> void:
	for link: Dictionary in screen._plank.go_pressed.get_connections():
		screen._plank.go_pressed.disconnect(link["callable"])
	_put(screen)
	screen.open()
	await process_frame
	var go := screen._plank._go
	screen._plank.lock(true)
	await _check_still(go)
	screen._plank.lock(false)
	await _check_go(go, true)
	screen.queue_free()
	await process_frame


func _check_editor() -> void:
	var screen := CardDeckEditorScreen.new()
	_put(screen)
	screen._plank.save_pressed.disconnect(screen._save)
	await process_frame
	var save := screen._plank._save
	await _check_still(save)
	screen._plank.show_count(MatchState.DECK_SIZE, false)
	await _check_go(save, true)
	screen.queue_free()
	await process_frame


## 一覧の中の「受け取る」。押したまま一覧を送ると、浮き上がって決まらない。
func _check_claims() -> void:
	var scroll := ScrollContainer.new()
	var rows := VBoxContainer.new()
	scroll.size = Vector2(ROOM, ROW_TALL * ROWS * 0.5)
	scroll.add_child(rows)
	_stage.add_child(scroll)
	TouchScroll.enable(scroll)
	var claims := [0]
	for i in ROWS:
		var row := ClaimRow.new()
		row.heading = "%d" % i
		row.claimed.connect(func(_from: Rect2) -> void: claims[0] += 1)
		rows.add_child(row.lay(ROOM, 1.0))
	await process_frame
	await process_frame
	var go: SandGo = (rows.get_child(1) as ClaimRow)._button
	await _check_go(go, false)
	claims[0] = 0
	var at := go.get_global_rect().get_center()
	_finger(at, true)
	await _until(func() -> bool: return go._sink.share() > NEARLY, "「受け取る」が、指で押しても沈まない")
	for i in SENDS:
		_drag(at + SEND * (i + 1))
		await process_frame
	await _until(_is_resting.bind(go), "押したまま一覧を送っても、「受け取る」が沈んだまま")
	_finger(at + SEND * SENDS, false)
	await process_frame
	_expect(scroll.scroll_vertical > 0, "「受け取る」の上から、一覧を送れない")
	_expect(claims[0] == 0, "一覧を送っただけで、受け取ってしまう")
	_expect(go._press == 0.0 or go._press_tween.is_valid(), "一覧を送った後、「受け取る」が押した色のまま")
	scroll.queue_free()
	await process_frame


## 押せないあいだは沈まない。
func _check_still(go: SandGo) -> void:
	var rest := _seen(go)
	_button(rest, LEFT, true)
	await process_frame
	await process_frame
	_expect(_is_resting(go), "「%s」が、押せないのに沈む" % go.title)
	_button(rest, LEFT, false)
	await process_frame


func _check_go(go: SandGo, heaps: bool) -> void:
	var what := "「%s」" % go.title
	var rest := _seen(go)
	var at := go.position
	var fired := [0]
	var count := func() -> void: fired[0] += 1
	go.pressed.connect(count)
	_button(rest, LEFT, true)
	await _until(func() -> bool: return go._sink.share() > NEARLY, what + "が、押しても沈まない")
	_expect(go._sink.depth_at(-1.0) > go._sink.depth_at(1.0), what + "の左を押しても、左が深く沈まない")
	_expect(go.position == at, what + "の、押せる範囲が動く")
	_expect((_pushed_by(go) > 0.0) == heaps, what + "の、砂の盛り上がりが違う")
	_move(rest, RIGHT)
	await _until(func() -> bool: return go._sink.tilt() > 0.0, what + "の傾きが指に付いてこない")
	_move(rest, OUTSIDE)
	await _until(func() -> bool: return go._sink.share() < 1.0 - NEARLY, what + "が、外へずらしても浮き上がらない")
	_button(rest, OUTSIDE, false)
	await _until(_is_resting.bind(go), what + "をやめた後、平らに戻らない")
	_expect(fired[0] == 0, what + "の外で離したのに進む")
	_button(rest, LEFT, true)
	await process_frame
	_button(rest, LEFT, false)
	_expect(fired[0] == 1, "%sを短く押して離しても、1回だけ進まない(%d回)" % [what, fired[0]])
	await _until(_is_resting.bind(go), what + "を離した後、平らに戻らない")
	_expect(_pushed_by(go) == 0.0, what + "を離した後、砂が盛り上がったまま")
	go.pressed.disconnect(count)


func _put(screen: SandScreen) -> void:
	_stage.add_child(screen)
	screen.visible = true
	screen.apply_orientation(_portrait)
	screen.settle()


## 砂に埋まらずに見えている所。
static func _seen(go: SandGo) -> Rect2:
	return Rect2(go.global_position, Vector2(go.size.x, go._seen()))


static func _is_resting(go: SandGo) -> bool:
	return not go.is_processing() and go._sink.depth() == 0.0


static func _pushed_by(go: SandGo) -> float:
	if go.sand == null:
		return 0.0
	var heap: Vector2 = go.sand._heaps.get(go, Vector2.ZERO)
	return heap.y


func _finger(at: Vector2, pressed: bool) -> void:
	var touch := InputEventScreenTouch.new()
	touch.pressed = pressed
	touch.position = at
	_stage.push_input(touch, true)
	var button := InputEventMouseButton.new()
	button.button_index = MOUSE_BUTTON_LEFT
	button.pressed = pressed
	button.device = InputEvent.DEVICE_ID_EMULATION
	button.position = at
	button.global_position = at
	_stage.push_input(button, true)


func _drag(at: Vector2) -> void:
	var drag := InputEventScreenDrag.new()
	drag.position = at
	drag.relative = SEND
	drag.velocity = SEND
	_stage.push_input(drag, true)
	var motion := InputEventMouseMotion.new()
	motion.device = InputEvent.DEVICE_ID_EMULATION
	motion.button_mask = MOUSE_BUTTON_MASK_LEFT
	motion.position = at
	motion.global_position = at
	motion.relative = SEND
	_stage.push_input(motion, true)
