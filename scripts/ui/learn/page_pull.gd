class_name PagePull
extends RefCounted
## 横に引いて隣のページへ送る手応え(GameDesign.md 16章 / Architecture.md 4.2節)。引いた割合だけを持ち、描くのは持ち主。

## つかんだので、動き始める。
signal woke
## 隣のページへ送り終えた(-1 = 前 / 1 = 次)。
signal turned(way: int)

## 押しただけの指のぶれと見なす長さ。
const SLACK := 8.0
## 離したら送られる割合と、払ったと見なす速さ。
const ENOUGH := 0.32
const FAST := 700.0
## 先の無い向きへ付いてくる長さの上限と、その重さ。
const EDGE := 80.0
const EDGE_SOFT := 240.0
## 指へ付いてくる速さと、離した後のばね(強さ・粘り)。
const PACE := 42.0
const SPRING := Vector2(230.0, 27.0)
const STEP := 1.0 / 240.0
const FASTEST := 7.0
## 着いたと見なす残りと速さ。
const STILL := Vector2(0.004, 0.06)
## 送られる途中でつかんだとき、先に送り終えたことにする割合。
const HALF := 0.5

## 1ページぶんの長さ。
var stride := 430.0
## `way` の向きにページがあるか。
var has_page := func(_way: int) -> bool: return true
## 引いた割合。正は次のページへ、負は前のページへ。
var share := 0.0
## 指が引いている。
var pulling := false

var _goal := 0.0
var _speed := 0.0
var _pressed := false
var _from := 0.0
var _last := 0.0
var _pace := FingerPace.new()


func feed(event: InputEvent) -> void:
	var button := event as InputEventMouseButton
	if button != null and button.button_index == MOUSE_BUTTON_LEFT:
		if button.pressed:
			_grab(button.position.x)
		elif _pressed:
			_let_go()
		return
	var motion := event as InputEventMouseMotion
	if motion != null and _pressed:
		_drag(motion.position.x)


func advance(delta: float) -> void:
	if pulling:
		_pace.tick(delta)
		share = lerpf(share, _goal, 1.0 - exp(-PACE * delta))
		return
	if not is_moving():
		return
	var left := delta
	while left > 0.0:
		var step := minf(left, STEP)
		_speed += ((_goal - share) * SPRING.x - _speed * SPRING.y) * step
		share += _speed * step
		left -= step
	if absf(_goal - share) < STILL.x and absf(_speed) < STILL.y:
		finish()


## 引いているか、離した後にまだ動いているか。
func is_moving() -> bool:
	return pulling or share != 0.0 or _goal != 0.0


## いま離したら送られる向き。送られないなら 0。
func tells() -> int:
	if not pulling:
		return roundi(_goal)
	return _way(share) if absf(share) > ENOUGH and _can(share) else 0


## 動いている途中を、行き先まで済ませる。
func finish() -> void:
	var way := 0 if pulling else roundi(_goal)
	stop()
	if way != 0:
		turned.emit(way)


## 引いた分を無かったことにして、いまのページで止める。
func stop() -> void:
	pulling = false
	_pressed = false
	share = 0.0
	_goal = 0.0
	_speed = 0.0


func _grab(x: float) -> void:
	if _goal != 0.0 and absf(share) > HALF:
		_pass()
	_pressed = true
	_last = x
	_from = x + share * stride
	pulling = is_moving()
	_goal = share
	_speed = 0.0
	_pace.start()


## 送られる途中でもう一度つかんだ。続けて払っても1ページずつ進むよう、先にページを替える。
func _pass() -> void:
	var way := roundi(_goal)
	share -= way
	_goal = 0.0
	turned.emit(way)


func _drag(x: float) -> void:
	_pace.move(x - _last)
	_last = x
	var gone := _from - x
	if not pulling:
		if absf(gone) < SLACK:
			return
		pulling = true
		_from -= SLACK * signf(gone)
		gone = _from - x
		woke.emit()
	_goal = _within(gone)


func _within(gone: float) -> float:
	if _can(gone):
		return clampf(gone / stride, -1.0, 1.0)
	return signf(gone) * EDGE * (1.0 - exp(-absf(gone) / EDGE_SOFT)) / stride


func _can(gone: float) -> bool:
	return has_page.call(_way(gone))


static func _way(gone: float) -> int:
	return 1 if gone > 0.0 else -1


## ならした位置ではなく、指の位置で決める(1コマで払い切った指も送るため)。
func _let_go() -> void:
	_pressed = false
	if not pulling:
		return
	pulling = false
	var run := -_pace.now()
	var goes := absf(_goal) > ENOUGH if absf(run) < FAST else signf(run) == signf(_goal)
	_speed = clampf(run / stride, -FASTEST, FASTEST)
	_goal = signf(_goal) if goes and _can(_goal) else 0.0
