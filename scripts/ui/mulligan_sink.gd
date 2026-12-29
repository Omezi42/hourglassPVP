class_name MulliganSink
extends Control
## マリガンの札が砂へ沈む動き(GameDesign.md 9章)。札ごとの沈み(0 = 立っている、1 = 沈めた)をばねで動かし、
## 足元の砂を盛り上げる。指が押し込んだ長さから沈みを決めるのもここで、札そのものは動かさない。

## 半分を越えて沈んだ / 戻った(まだ決まっていない)。
signal tipped(index: int, down: bool)

## 沈める深さ(札の高さに対する比。名前は隠さない)と、押し込みきる長さ(同じ)。
const DEPTH := 0.20
const REACH := 0.36
## 押しただけの指のぶれと見なす長さ。
const SLACK := 8.0
## 先へ倒れる境目と、戻るときの遊び。
const TIP := 0.5
const TIP_BACK := 0.07
## 境目の手前は指より遅れて重く、越えると先へ沈む。
const HEAVY := 0.74
const TIPPED := 0.88
## ばねの強さと粘り。
const SPRING := Vector2(300.0, 30.0)
const SPRING_TIPPED := Vector2(420.0, 25.0)
const STEP := 1.0 / 240.0
const STILL := 0.001
## 沈みきった先・立っている上へ引いたときの、重い遊び。
const OVER := 0.16
const OVER_PULL := 1.6
## 乗せた札が浮く速さ。
const RAISE_PACE := 26.0
## 足元の砂の盛り上がりと、置く所(札の幅に対する比)・大きさ・見せない高さ。
const BULGE := 1.1
const FOOT_X := 0.46
const FOOT_WIDE := 1.34
const FLAT := 0.03

var _sunk: Array[float] = []
var _speed: Array[float] = []
var _goal: Array[float] = []
var _raise: Array[float] = []
var _feet: Array[SandFoot] = []
var _tall := 0.0
## つかんでいる札・つかんだ高さ・つかんだときの沈み。
var _held := -1
var _from := 0.0
var _began := false
var _dragging := false
var _down := false


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## 札の左下の角(`corners`)へ足元の砂を置く。`grounds` は札ごとの砂の面。
func lay(corners: Array[Vector2], grounds: Array[SandGround], card: Vector2) -> void:
	_tall = card.y
	_held = -1
	for foot in _feet:
		foot.queue_free()
	_feet.clear()
	for list: Array[float] in [_sunk, _speed, _goal, _raise]:
		list.resize(corners.size())
	for i in corners.size():
		var foot := SandFoot.new(SandFoot.Part.DRIFT)
		add_child(foot)
		var at := corners[i] + Vector2(card.x * FOOT_X, -1.0)
		foot.settle(grounds[i], at, at, card.x * FOOT_WIDE, 1.0)
		_feet.append(foot)
	_heap()


## 新しい手札のために、全部を立たせる。
func clear() -> void:
	for list: Array[float] in [_sunk, _speed, _goal, _raise]:
		list.fill(0.0)


func aim(index: int, down: bool) -> void:
	_goal[index] = float(down)


## 動きを飛ばして、行き先へそろえる。
func settle() -> void:
	_held = -1
	for i in _goal.size():
		_goal[i] = roundf(clampf(_goal[i], 0.0, 1.0))
		_sunk[i] = _goal[i]
		_speed[i] = 0.0
		_raise[i] = 0.0
	_heap()


## 沈みぶんの長さ(下向き)。`lift` は乗せたときに浮く高さ。
func drop(index: int, lift := 0.0) -> float:
	if index >= _sunk.size():
		return 0.0
	return _tall * DEPTH * _sunk[index] - lift * _raise[index]


func hide_feet() -> void:
	for foot in _feet:
		foot.visible = false


# --- 指 -----------------------------------------------------------------


func grab(index: int, y: float, down: bool) -> void:
	_held = index
	_from = y
	_began = down
	_down = down
	_dragging = false


func is_held(index: int) -> bool:
	return _held == index


## 押し込んでいる最中の札の番号。無ければ -1。
func dragged() -> int:
	return _held if _dragging else -1


func push(y: float) -> void:
	if not _dragging and absf(y - _from) < SLACK:
		return
	_dragging = true
	var way := float(_began) + (y - _from) / (_tall * REACH)
	var down := way > (TIP - TIP_BACK if _down else TIP)
	if down != _down:
		_down = down
		tipped.emit(_held, down)
	if down:
		var rest := clampf((way - TIP) / (1.0 - TIP), -1.0, 1.0)
		_goal[_held] = lerpf(TIPPED, 1.0, rest) + _slack(way - 1.0)
	else:
		_goal[_held] = maxf(way, 0.0) * HEAVY - _slack(-way)


## 手を離す。沈める札に決まったかを返す。
func let_go() -> bool:
	_goal[_held] = float(_down)
	_held = -1
	_dragging = false
	return _down


static func _slack(over: float) -> float:
	return OVER * (1.0 - 1.0 / (1.0 + over * OVER_PULL)) if over > 0.0 else 0.0


# --- 動き ---------------------------------------------------------------


## 1コマ進める。`hovered` は浮かせる札の番号。まだ動いていれば true。
func advance(delta: float, hovered: int) -> bool:
	var moving := _held >= 0
	for i in _sunk.size():
		var spring := SPRING_TIPPED if _goal[i] > TIP else SPRING
		var left := delta
		while left > 0.0:
			var step := minf(left, STEP)
			_speed[i] += ((_goal[i] - _sunk[i]) * spring.x - _speed[i] * spring.y) * step
			_sunk[i] += _speed[i] * step
			left -= step
		var up := float(hovered == i and _held != i)
		_raise[i] = lerpf(_raise[i], up, 1.0 - exp(-delta * RAISE_PACE))
		if (
			absf(_goal[i] - _sunk[i]) < STILL
			and absf(_speed[i]) < STILL
			and absf(up - _raise[i]) < STILL
		):
			_sunk[i] = _goal[i]
			_speed[i] = 0.0
			_raise[i] = up
		else:
			moving = true
	_heap()
	return moving


func _heap() -> void:
	for i in _feet.size():
		_feet[i].grow = maxf(_sunk[i] * BULGE, 0.0)
		_feet[i].visible = _feet[i].grow > FLAT
