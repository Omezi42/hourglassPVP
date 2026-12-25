extends RefCounted
## 横に引いてページを送る手応え(`PagePull`)の、送る・戻る・先が無い・続けて払うの分かれ目を確かめる。

const STRIDE := 400.0
const FRAME := 1.0 / 60.0
const PULL_FRAMES := 30
## ばねが止まるまでの上限。
const REST_FRAMES := 240
const FLICK := 160.0

var _turns: Array[int] = []


func run(assert_true: Callable) -> void:
	_test_let_go(assert_true)
	_test_flick(assert_true)
	_test_edge(assert_true)
	_test_catch(assert_true)


## ゆっくり引いて止めて離す。離す前に、送られるかどうかが読める。
func _test_let_go(assert_true: Callable) -> void:
	for way: int in [-1, 1]:
		var near := _made()
		_drag(near, -way * STRIDE * 0.25)
		assert_true.call(near.tells() == 0, "PagePull: a short pull tells nothing %d" % way)
		_release(near)
		assert_true.call(_turns.is_empty(), "PagePull: a short pull goes back %d" % way)
		var far := _made()
		_drag(far, -way * STRIDE * 0.6)
		assert_true.call(far.tells() == way, "PagePull: a long pull tells the page %d" % way)
		_release(far)
		assert_true.call(_turns == [way], "PagePull: a long pull turns one page %d" % way)
		assert_true.call(far.share == 0.0, "PagePull: comes to rest %d" % way)


## 1コマの中で押して払って離しても送られる。押しただけでは送られない。
func _test_flick(assert_true: Callable) -> void:
	var flick := _made()
	flick.feed(_button(0.0, true))
	flick.feed(_motion(-FLICK))
	flick.feed(_button(-FLICK, false))
	_settle(flick)
	assert_true.call(_turns == [1], "PagePull: a flick inside one frame turns")
	var tap := _made()
	tap.feed(_button(0.0, true))
	tap.feed(_motion(PagePull.SLACK * 0.5))
	tap.feed(_button(0.0, false))
	assert_true.call(not tap.is_moving(), "PagePull: a wobble is not a pull")


func _test_edge(assert_true: Callable) -> void:
	var last := _made()
	last.has_page = func(way: int) -> bool: return way < 0
	_drag(last, -STRIDE)
	assert_true.call(last.share > 0.0, "PagePull: the edge follows a little")
	assert_true.call(last.share * STRIDE < PagePull.EDGE, "PagePull: the edge is heavy")
	_release(last)
	assert_true.call(_turns.is_empty(), "PagePull: nothing past the edge")


## 送られる途中でもう一度つかんでも、続けて払えば1ページずつ進む。
func _test_catch(assert_true: Callable) -> void:
	var twice := _made()
	_drag(twice, -STRIDE * 0.8)
	twice.feed(_button(-STRIDE * 0.8, false))
	twice.advance(FRAME)
	var before := twice.share
	twice.feed(_button(0.0, true))
	assert_true.call(_turns == [1], "PagePull: catching past half passes the page")
	assert_true.call(is_equal_approx(twice.share, before - 1.0), "PagePull: it does not jump")
	twice.feed(_motion(-FLICK * 2.0))
	twice.feed(_button(-FLICK * 2.0, false))
	_settle(twice)
	assert_true.call(_turns == [1, 1], "PagePull: two flicks turn two pages")


func _made() -> PagePull:
	var pull := PagePull.new()
	pull.stride = STRIDE
	_turns = []
	pull.turned.connect(func(way: int) -> void: _turns.append(way))
	return pull


func _drag(pull: PagePull, by: float) -> void:
	pull.feed(_button(0.0, true))
	for i in range(1, PULL_FRAMES * 2 + 1):
		pull.feed(_motion(by * minf(i / float(PULL_FRAMES), 1.0)))
		pull.advance(FRAME)


func _release(pull: PagePull) -> void:
	pull.feed(_button(0.0, false))
	_settle(pull)


func _settle(pull: PagePull) -> void:
	for i in REST_FRAMES:
		if not pull.is_moving():
			return
		pull.advance(FRAME)


func _button(x: float, pressed: bool) -> InputEventMouseButton:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = pressed
	event.position = Vector2(x, 0.0)
	return event


func _motion(x: float) -> InputEventMouseMotion:
	var event := InputEventMouseMotion.new()
	event.position = Vector2(x, 0.0)
	return event
