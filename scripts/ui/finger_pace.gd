class_name FingerPace
extends RefCounted
## 指の速さ(1秒あたりの画素)。コマごとの動きをならして持つ。払ったかどうかと、離した後の勢いに使う。

## ならす割合と、その基準のコマ数。
const BLEND := 0.45
const RATE := 60.0

var _speed := 0.0
## まだ時間で割っていない動き。
var _moved := 0.0


func start() -> void:
	_speed = 0.0
	_moved = 0.0


func move(by: float) -> void:
	_moved += by


func tick(delta: float) -> void:
	if delta <= 0.0:
		return
	_speed = lerpf(_speed, _moved / delta, 1.0 - pow(1.0 - BLEND, delta * RATE))
	_moved = 0.0


## 離した瞬間の速さ。同じコマの中で動いて離した指も数える。
func now() -> float:
	return _speed if _moved == 0.0 else lerpf(_speed, _moved * RATE, BLEND)
