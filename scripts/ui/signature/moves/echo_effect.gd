extends SandMove
## エコーの設置(GameDesign.md 9章): 駒の頭上に砂が集まって音叉になり、震えて鳴る。音の輪が砂の面を走り、
## 縁で跳ね返って戻ると音叉がもう一度震え、戻ってきた砂が札になって山札へ飛ぶ。

const FORM := 0.18
const OUT := 0.16
const BACK := 0.16
const FLY := 0.24
const SETTLE := 0.10
const SIDE := 116.0
const STEM := Vector2(0.0, 0.40)
## モチーフの絵の、音叉の左右の幅(外側の音の線は、砂の面を走る輪で見せるため外す)。
const FORK_HALF := 0.26
const LIFT := 58.0
## 震えの幅と速さ。
const SHAKE := 4.0
const SHAKE_SPEED := 118.0
const WIDEN := 0.09
const RING := 150.0
const RING_STEPS_WIDE := 48
const HOP := 60
const CARD_SIDE := 62.0
const CARD_SMALL := 0.55
const CARD_TURN := 0.5
const ARC := 54.0
const TAIL := 60

var _fork: SandFigure
var _slip: SandFigure
var _hung := Vector2.ZERO
var _made_at := Vector2.ZERO
var _goal := Vector2.ZERO


func impact_at() -> float:
	return FORM + OUT + BACK + FLY


func duration() -> float:
	return impact_at() + SETTLE


func top_extent() -> float:
	return (LIFT + SIDE * 0.9) * zoom


func prepare() -> void:
	_shape()
	SandForms.slip()


func _shape() -> SandShape:
	return SandForms.trimmed(card, func(at: Vector2) -> bool: return absf(at.x) < FORK_HALF)


func open() -> void:
	_goal = deck()
	_hung = overhead(LIFT)
	_made_at = _hung - Vector2(0.0, SIDE * 0.45 * zoom)
	_fork = figure(SIDE * zoom, _hung, from, STEM, _shape())
	_slip = SandFigure.make(
		SandForms.slip(), CARD_SIDE * zoom, colors, Vector2.ZERO, foot - _made_at, RING * 0.3 * zoom
	)
	_slip.gather = 0.0
	keep(_slip)
	_ring_of_sound()
	var tail := spray(TAIL, Vector2(12, 14) * zoom, Vector2.ZERO, Vector2(40, 40))
	tail.gravity *= 0.15
	tail.life = 0.30 * pace
	tail.size = 2.6
	tail.delay = (FORM + OUT + BACK) * pace
	stage.grains.trail(FLY * pace, _flown, tail)


## 外へ走る輪と、縁で小さく跳ねる砂と、内へ戻る輪。
func _ring_of_sound() -> void:
	var flat := Vector2(1.0, RING_FLAT)
	var speed := RING * zoom / OUT
	for i in RING_STEPS_WIDE:
		var way := Vector2.from_angle(TAU * i / RING_STEPS_WIDE) * flat
		_wave(foot + way * RING * zoom * 0.12, way * speed, OUT, FORM)
		_wave(foot + way * RING * zoom, way * -speed, BACK, FORM + OUT)
		var hop := spray(1, Vector2(4, 2), Vector2(0, -120) + way * 60.0, Vector2(50, 60))
		hop.life = 0.26 * pace
		hop.delay = (FORM + OUT) * pace
		hop.floor_y = foot.y + way.y * RING * zoom + 3.0
		stage.grains.burst(foot + way * RING * zoom, hop)


func _wave(at: Vector2, speed: Vector2, seconds: float, delay: float) -> void:
	var grain := spray(3, Vector2(5, 3), speed, Vector2(24, 8))
	grain.gravity = 0.0
	grain.life = seconds * 1.25 * pace
	grain.delay = delay * pace
	grain.size = 3.6
	stage.grains.burst(at, grain)


func _flown(k: float) -> Vector2:
	var along := k * k * (3.0 - 2.0 * k)
	return _made_at.lerp(_goal, along) - Vector2(0.0, ARC * zoom * sin(along * PI))


func pose(t: float) -> void:
	_fork.gather = phase(t, 0.0, FORM * 1.1)
	var first := 1.0 - phase(t, FORM, OUT + BACK * 0.6)
	var again := 0.7 * (1.0 - phase(t, FORM + OUT + BACK * 0.8, 0.16))
	var loud := 0.0
	if t >= FORM:
		loud = first if t < FORM + OUT + BACK * 0.8 else again
	_fork.position = _hung + Vector2(sin(t * SHAKE_SPEED) * SHAKE * loud, 0.0) * zoom
	_fork.scale.x = 1.0 + WIDEN * loud * cos(t * SHAKE_SPEED)
	_fork.blow_toward(Vector2.ZERO, 40.0)
	_fork.loose = phase(t, FORM + OUT + BACK, 0.16)
	_slip.gather = phase(t, FORM + OUT + BACK * 0.4, BACK * 0.6 + FLY * 0.25)
	var fly := phase(t, FORM + OUT + BACK, FLY)
	_slip.position = _flown(fly)
	_slip.rotation = CARD_TURN * sin(fly * PI) * signf(_goal.x - from.x)
	_slip.scale = Vector2.ONE * lerpf(1.0, CARD_SMALL, fly)
	_slip.blow_toward(Vector2(0.0, 6.0), 20.0)
	_slip.loose = phase(t, impact_at(), SETTLE)


func struck() -> void:
	var puff := spray(HOP, Vector2(16, 5) * zoom, Vector2(0, -60), Vector2(160, 90))
	puff.life = 0.36 * pace
	stage.grains.burst(_goal, puff)
