extends RefCounted
## `SandGrains`: 画面が動いているあいだ粒は寿命まで残り、画面が隠れて止まると消える(戻ったときに続きから飛ばない)。

const LIFE := 0.6
const FRAMES := 3


func run(assert_true: Callable, root: Window) -> void:
	var screen := Control.new()
	var grains := SandGrains.new()
	screen.add_child(grains)
	root.add_child(screen)
	await _frames(root)
	_burst(grains)
	grains._process(LIFE * 0.5)
	assert_true.call(grains.visible, "SandGrains: grains stay while the screen runs")
	var clock := grains._clock
	screen.visible = false
	screen.visible = true
	assert_true.call(
		grains.visible and grains._clock == clock,
		"SandGrains: hiding alone does not cut grains short"
	)
	screen.process_mode = Node.PROCESS_MODE_DISABLED
	assert_true.call(not grains.visible, "SandGrains: a stopped screen drops its grains")
	screen.process_mode = Node.PROCESS_MODE_INHERIT
	await _frames(root)
	assert_true.call(not grains.visible, "SandGrains: dropped grains do not come back")
	_burst(grains)
	assert_true.call(grains.visible, "SandGrains: new grains fly after coming back")
	screen.queue_free()


static func _burst(grains: SandGrains) -> void:
	var spray := SandGrains.spray(4, [Color.WHITE], Vector2.ONE, Vector2.UP)
	spray.life = LIFE
	grains.burst(Vector2.ZERO, spray)


func _frames(root: Window) -> void:
	for i in FRAMES:
		await root.get_tree().process_frame
