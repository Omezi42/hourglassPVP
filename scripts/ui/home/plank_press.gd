class_name PlankPress
extends RefCounted
## 板を押し込む動き(Architecture.md 4.0.7節)。指のある側ほど深く沈み、離すと跳ね返る。上に立つ器の揺れと浮きも持つ。
## 描くのは持ち主。横の位置は、どれも板の左端から右端までを -1〜1 で表す。

## 跳ねて板を離れた器が、板へ戻った。
signal landed

## 指の側が、真ん中よりどれだけ余計に沈むか。
const TILT := 0.7
const FOLLOW_PACE := 20.0
## ばねの速さと粘り。押し込む / やめて浮き上がる / 決まって跳ね返る / 上に立つ器の揺れ。
const PRESS := Vector2(48.0, 0.95)
const CANCEL := Vector2(26.0, 0.8)
const POP := Vector2(30.0, 0.24)
const SWAY := Vector2(20.0, 0.22)
const STEP := 1.0 / 240.0
## 浮いた器が落ちる重さ。
const FALL := 4600.0
## これより高く浮いてから戻ったら、着いた知らせを出す。
const LAND_HEIGHT := 1.0
## 止まったと見なす沈みと速さ。
const STILL := Vector2(0.05, 2.0)
const STILL_LEAN := Vector2(0.0002, 0.01)

## いちばん深く沈む量と、板の半分の幅。
var deep := 0.0
var half := 1.0
## 上に立つ器の位置。
var rider := 0.0
var held := false
## 指の位置(少し遅れて付いてくる)。
var finger := 0.0
var _aim := 0.0
var _inside := false
var _spring := CANCEL
var _depth := 0.0
var _rate := 0.0
var _lean := 0.0
var _lean_rate := 0.0
## 器が板から浮いている高さと、その速さ(上が正)。
var _air := 0.0
var _air_rate := 0.0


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


## 動きを止めて平らに戻す。
func settle() -> void:
	held = false
	_depth = 0.0
	_rate = 0.0
	_lean = 0.0
	_lean_rate = 0.0
	_air = 0.0
	_air_rate = 0.0


func is_still() -> bool:
	if held or _air > 0.0 or absf(_depth) > STILL.x or absf(_rate) > STILL.y:
		return false
	return absf(_lean) < STILL_LEAN.x and absf(_lean_rate) < STILL_LEAN.y


func advance(delta: float) -> void:
	finger = lerpf(finger, _aim, 1.0 - exp(-delta * FOLLOW_PACE))
	var goal := deep if held and _inside else 0.0
	var highest := _air
	var left := delta
	while left > 0.0:
		var step := minf(left, STEP)
		left -= step
		_rate += _pull(goal - _depth, _rate, _spring) * step
		_depth += _rate * step
		_lean_rate += _pull(tilt() - _lean, _lean_rate, SWAY) * step
		_lean += _lean_rate * step
		_fly(step)
	if highest > LAND_HEIGHT and _air == 0.0:
		landed.emit()


## 板の真ん中の沈み(下が正。跳ねているあいだは負)。
func depth() -> float:
	return _depth


## 沈みきった深さに対する割合(0〜1)。
func share() -> float:
	return clampf(_depth / deep, 0.0, 1.0) if deep > 0.0 else 0.0


## 板の傾き(ラジアン)。
func tilt() -> float:
	return atan(_depth * TILT * finger / half)


## 上に立つ器の足元の沈みと、器の傾き。
func rider_drop() -> float:
	return _depth * _sunk(rider) - _air


func rider_lean() -> float:
	return _lean


static func _pull(gap: float, rate: float, spring: Vector2) -> float:
	return (gap * spring.x - 2.0 * spring.y * rate) * spring.x


## 真ん中に比べて、`at` の所がどれだけ沈むか。
func _sunk(at: float) -> float:
	return 1.0 + TILT * finger * at


## 板が上がる勢いで、器が板を離れて落ちてくる。
func _fly(step: float) -> void:
	var up := -_rate * _sunk(rider)
	if _air == 0.0 and up >= _air_rate - FALL * step:
		_air_rate = up
		return
	_air_rate -= FALL * step
	_air = maxf(_air + (_air_rate - up) * step, 0.0)
