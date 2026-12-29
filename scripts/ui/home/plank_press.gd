class_name PlankPress
extends RefCounted
## 板を押し込む動き(Architecture.md 4.0.7節)。指のある側ほど深く沈み、離すと跳ね返る。上に立つ器(`PlankRider`)も進める。
## 描くのは持ち主。横の位置は、どれも板の左端から右端までを -1〜1 で表す。

## 指の側が、真ん中よりどれだけ余計に沈むか。
const TILT := 0.7
const FOLLOW_PACE := 20.0
## ばねの速さと粘り。押し込む / やめて浮き上がる / 決まって跳ね返る。
const PRESS := Vector2(48.0, 0.95)
const CANCEL := Vector2(26.0, 0.8)
const POP := Vector2(30.0, 0.24)
## 重い物が着いたときの、ばね・下がり始める速さ・先に立っている器の揺れ。
const LAND := Vector2(30.0, 0.42)
const LAND_RATE := 330.0
const LAND_SWAY := 1.3
const STEP := 1.0 / 240.0
## 止まったと見なす沈みと速さ。
const STILL := Vector2(0.05, 2.0)

## いちばん深く沈む量と、板の半分の幅。
var deep := 0.0
var half := 1.0
var held := false
## 指の位置(少し遅れて付いてくる)。
var finger := 0.0
var riders: Array[PlankRider] = []
var _aim := 0.0
var _inside := false
var _spring := CANCEL
var _depth := 0.0
var _rate := 0.0


## `at` の所に立つ器を足す。
func carry(at := 0.0) -> PlankRider:
	var rider := PlankRider.new()
	rider.at = at
	riders.append(rider)
	return rider


func grip(at: float) -> void:
	held = true
	_inside = true
	_spring = PRESS
	_aim = clampf(at, -1.0, 1.0)
	finger = _aim


## 指が動いた。板の外へ出ると浮き上がり、戻ると沈む。
func move(at: float, inside: bool) -> void:
	_aim = clampf(at, -1.0, 1.0)
	_inside = inside
	_spring = PRESS if inside else CANCEL


## 指が離れた。`fired` は押したことが決まったとき。
func let_go(fired: bool) -> void:
	held = false
	_spring = POP if fired else CANCEL


## 押していない板の `at` に、重い物が着いた。少し沈んで戻る。
func take_weight(at: float) -> void:
	if held:
		return
	_aim = clampf(at, -1.0, 1.0)
	finger = _aim
	_spring = LAND
	_rate = LAND_RATE
	shake(LAND_SWAY)


## 動きを止めて平らに戻す。
func settle() -> void:
	held = false
	_depth = 0.0
	_rate = 0.0
	for rider in riders:
		rider.settle()


func is_still() -> bool:
	if held or absf(_depth) > STILL.x or absf(_rate) > STILL.y:
		return false
	return riders.all(func(rider: PlankRider) -> bool: return rider.is_still())


func advance(delta: float) -> void:
	finger = lerpf(finger, _aim, 1.0 - exp(-delta * FOLLOW_PACE))
	var goal := deep if held and _inside else 0.0
	var left := delta
	while left > 0.0:
		var step := minf(left, STEP)
		left -= step
		_rate += pull(goal - _depth, _rate, _spring) * step
		_depth += _rate * step
		for rider in riders:
			rider.advance(tilt(), -_rate * _sunk(rider.at), step)


## 上に立つ器を、指のある側へ向けて揺らす。
func shake(speed: float) -> void:
	for rider in riders:
		rider.shook.emit(speed * signf(finger - rider.at))


## 板の真ん中の沈み(下が正。跳ねているあいだは負)。
func depth() -> float:
	return _depth


## 横の位置 `at` での沈み。
func depth_at(at: float) -> float:
	return _depth * _sunk(at)


## 沈みきった深さに対する割合(0〜1)。
func share() -> float:
	return clampf(_depth / deep, 0.0, 1.0) if deep > 0.0 else 0.0


## 板の傾き(ラジアン)。
func tilt() -> float:
	return atan(_depth * TILT * finger / half)


## 上に立つ器の足元の沈み。
func drop_of(rider: PlankRider) -> float:
	return depth_at(rider.at) - rider.air


## ばねが引く強さ。`spring` は速さと粘り。
static func pull(gap: float, rate: float, spring: Vector2) -> float:
	return (gap * spring.x - 2.0 * spring.y * rate) * spring.x


## 真ん中に比べて、`at` の所がどれだけ沈むか。
func _sunk(at: float) -> float:
	return 1.0 + TILT * finger * at
