extends SandMove
## ソードの設置(GameDesign.md 9章): 駒の頭上に砂が集まって剣になり、切っ先を相手の体力の溝へ向けて引き、
## 一直線に突き刺さる。刺さった所で刃が震えて止まり、柄から砂に戻ってこぼれる。

const FORM := 0.22
const AIM := 0.18
const THRUST := 0.12
const STUCK := 0.14
const CRUMBLE := 0.24
const SIDE := 124.0
const LIFT := 92.0
## 絵の剣の切っ先の向き(右上)と、まん中から切っ先までの長さ(高さを1として)。
const POINTS := -PI * 0.25
const REACH := 0.68
## 構えの傾き(狙う向きから)と、突く前に引く長さ。
const COCKED := 0.95
const PULL := 52.0
const QUIVER := 0.075
const QUIVERS := 3.0
const TAIL := 110
## 刺さった所から刃の両脇へ割れる砂。
const SPLIT := 30
const SPLIT_SPEED := 430.0

var _sword: SandFigure
var _rest := Vector2.ZERO
var _aim := Vector2.UP
var _end := Vector2.ZERO
## 右から構えるなら1、左からなら-1。
var _way := 1.0


func impact_at() -> float:
	return FORM + AIM + THRUST


func duration() -> float:
	return impact_at() + STUCK + CRUMBLE


func top_extent() -> float:
	return (LIFT + SIDE * 0.5) * zoom


func prepare() -> void:
	_shape()


## 刃の面を縁の線の内側まで砂で埋めた剣。
func _shape() -> SandShape:
	return SandForms.trimmed(card, func(_at: Vector2) -> bool: return true)


func open() -> void:
	var side := SIDE * zoom
	_rest = overhead(LIFT)
	_aim = (targets[0] - _rest).normalized()
	_end = targets[0] - _aim * REACH * side
	_way = 1.0 if targets[0].x <= from.x else -1.0
	_sword = figure(side, _rest, from, Vector2.ZERO, _shape())
	var tail := spray(TAIL, Vector2(16, 16) * zoom, _aim * -90.0, Vector2(60, 60))
	tail.gravity *= 0.12
	tail.life = 0.30 * pace
	tail.delay = (FORM + AIM) * pace
	stage.grains.trail(THRUST * pace, _thrust, tail)


func _thrust(k: float) -> Vector2:
	return (_rest - _aim * PULL * zoom).lerp(_end, pow(k, 2.2))


func pose(t: float) -> void:
	_sword.gather = phase(t, 0.0, FORM * 1.25)
	var turned := back_out(phase(t, FORM * 0.6, AIM + FORM * 0.2))
	var angle := _aim.angle() - POINTS + COCKED * _way * (1.0 - turned)
	var stuck := phase(t, impact_at(), STUCK)
	angle += QUIVER * sin(stuck * TAU * QUIVERS) * (1.0 - stuck)
	_sword.rotation = angle
	if t < FORM + AIM:
		_sword.position = _rest - _aim * PULL * zoom * ease(phase(t, FORM, AIM), 0.5)
	else:
		_sword.position = _thrust(phase(t, FORM + AIM, THRUST))
	_sword.blow_toward(Vector2(0.0, 12.0), 130.0)
	_sword.loose = phase(t, impact_at() + STUCK, CRUMBLE)


func struck() -> void:
	strike(0, _aim * -120.0)
	for way: float in [-1.0, 1.0]:
		var speed := _aim.orthogonal() * way * SPLIT_SPEED - _aim * 110.0
		var split := spray(SPLIT, Vector2(8, 5) * zoom, speed, Vector2(200, 80))
		split.life = 0.42 * pace
		split.size = 3.4
		stage.grains.burst(targets[0], split)
