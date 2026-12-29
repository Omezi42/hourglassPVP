extends RefCounted
## 板を押し込む動き(`PlankPress`)の、沈む・傾きが付いてくる・やめる・跳ね返るの分かれ目を確かめる。

const FRAME := 1.0 / 60.0
const DEEP := 14.0
const HALF := 600.0
const RIDER := -0.75
## 指を止めて待つコマ数・離して見るコマ数・止まるまでの上限。
const HOLD_FRAMES := 24
const LEAVE_FRAMES := 60
const REST_FRAMES := 240
## 沈みきった・はね上がったと見なす割合。
const NEARLY := 0.9
const POPPED := 0.25

var _landings := 0


func run(assert_true: Callable) -> void:
	_test_press(assert_true)
	_test_cancel(assert_true)
	_test_pop(assert_true)
	_test_weight(assert_true)


func _test_press(assert_true: Callable) -> void:
	var press := _made()
	press.grip(RIDER)
	_run(press, HOLD_FRAMES)
	assert_true.call(press.share() > NEARLY, "PlankPress: the plank sinks")
	assert_true.call(press.tilt() < 0.0, "PlankPress: the side under the finger is deeper")
	assert_true.call(
		press.drop_of(press.riders[0]) > press.depth(), "PlankPress: the rider sinks with it"
	)
	press.move(-RIDER, true)
	_run(press, HOLD_FRAMES)
	assert_true.call(press.tilt() > 0.0, "PlankPress: the tilt follows the finger")
	assert_true.call(
		press.drop_of(press.riders[0]) < press.depth(), "PlankPress: the far side rises"
	)


## 外へ出ると、離す前に浮き上がる。跳ねはしない。戻れば沈む。
func _test_cancel(assert_true: Callable) -> void:
	var press := _made()
	press.grip(0.0)
	_run(press, HOLD_FRAMES)
	press.move(0.0, false)
	var highest := _run(press, HOLD_FRAMES)
	assert_true.call(press.share() < 1.0 - NEARLY, "PlankPress: leaving lifts it before release")
	assert_true.call(highest < DEEP * POPPED, "PlankPress: leaving does not pop")
	press.move(0.0, true)
	_run(press, HOLD_FRAMES)
	assert_true.call(press.share() > NEARLY, "PlankPress: coming back sinks it again")
	press.move(0.0, false)
	press.let_go(false)
	_until_still(press)
	assert_true.call(press.is_still(), "PlankPress: comes to rest after leaving")


## 決まると元の高さより上まで跳ね、器が浮いて戻り、止まる。
func _test_pop(assert_true: Callable) -> void:
	for at: float in [RIDER, 0.0, -RIDER]:
		var press := _made()
		press.grip(at)
		_run(press, HOLD_FRAMES)
		press.let_go(true)
		var highest := _run(press, LEAVE_FRAMES)
		assert_true.call(highest > DEEP * POPPED, "PlankPress: letting go pops %.2f" % at)
		_until_still(press)
		assert_true.call(press.is_still(), "PlankPress: comes to rest %.2f" % at)
		if at == RIDER:
			assert_true.call(_landings > 0, "PlankPress: the rider leaves and lands")


## 重い物が着くと、その側へ傾いて沈み、止まる。押している最中は指に任せる。
func _test_weight(assert_true: Callable) -> void:
	var press := _made()
	press.take_weight(-RIDER)
	press.advance(FRAME)
	assert_true.call(press.depth() > 0.0, "PlankPress: a landing weight sinks it")
	assert_true.call(press.tilt() > 0.0, "PlankPress: the side the weight landed on is deeper")
	_until_still(press)
	assert_true.call(press.is_still(), "PlankPress: comes to rest after the weight")
	press.settle()
	press.grip(RIDER)
	press.take_weight(-RIDER)
	_run(press, HOLD_FRAMES)
	assert_true.call(press.tilt() < 0.0, "PlankPress: a weight does not move a held plank")


func _made() -> PlankPress:
	var press := PlankPress.new()
	press.deep = DEEP
	press.half = HALF
	_landings = 0
	press.carry(RIDER).landed.connect(func() -> void: _landings += 1)
	return press


## 進めたあいだに、元の高さからいちばん上がった量。
func _run(press: PlankPress, frames: int) -> float:
	var highest := 0.0
	for i in frames:
		press.advance(FRAME)
		highest = maxf(highest, -press.depth())
	return highest


func _until_still(press: PlankPress) -> void:
	for i in REST_FRAMES:
		if press.is_still():
			return
		press.advance(FRAME)
