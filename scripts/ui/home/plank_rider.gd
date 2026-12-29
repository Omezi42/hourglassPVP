class_name PlankRider
extends RefCounted
## 押し込む板の上に立つ器1つの、揺れと浮き(Architecture.md 4.0.7節)。`PlankPress` が進める。描くのは持ち主。

## 沈む・跳ねる勢いで、器の中が揺れる(回る速さ)。
signal shook(speed: float)
## 跳ねて板を離れた器が、板へ戻った。
signal landed

## 揺れのばねの速さと粘り。
const SWAY := Vector2(20.0, 0.22)
## 浮いた器が落ちる重さ。
const FALL := 4600.0
## これより高く浮いてから戻ったら、着いた知らせを出す。
const LAND_HEIGHT := 1.0
## 止まったと見なす傾きと速さ。
const STILL := Vector2(0.0002, 0.01)

## 立っている所(板の左端から右端までが -1〜1)。
var at := 0.0
## 器の傾き(ラジアン)と、板から浮いている高さ。
var lean := 0.0
var air := 0.0
var _lean_rate := 0.0
var _air_rate := 0.0
var _highest := 0.0


func settle() -> void:
	lean = 0.0
	air = 0.0
	_lean_rate = 0.0
	_air_rate = 0.0
	_highest = 0.0


func is_still() -> bool:
	return air == 0.0 and absf(lean) < STILL.x and absf(_lean_rate) < STILL.y


## `tilt` は板の傾き、`up` は足元の板が上がる速さ。
func advance(tilt: float, up: float, step: float) -> void:
	_lean_rate += PlankPress.pull(tilt - lean, _lean_rate, SWAY) * step
	lean += _lean_rate * step
	if air == 0.0 and up >= _air_rate - FALL * step:
		_air_rate = up
		return
	_air_rate -= FALL * step
	air = maxf(air + (_air_rate - up) * step, 0.0)
	_highest = maxf(_highest, air)
	if air == 0.0:
		if _highest > LAND_HEIGHT:
			landed.emit()
		_highest = 0.0
