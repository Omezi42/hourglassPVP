extends SandMove
## ダッシュの登場(GameDesign.md 9章): 器の形の砂が、持ち主の側から砂を蹴立てて走り込み、くぼみで急に止まる。
## 止まった勢いで砂が前へ飛び、その中に器が立つ。走った跡に轍が残る。

const RUN := 0.22
const BRAKE := 0.26
const STAND := 0.14
## 走り出す所(くぼみから)。相手の側では奥から来るため、縦を縮めて裏返す。
const START := Vector2(-270.0, 66.0)
const FAR_DEPTH := -0.45
const LEAN := 0.34
const TIP_BACK := -0.10
## 後ろに続く残像の遅れと濃さ。
const LAGS: Array[float] = [0.045, 0.0]
const FAINT: Array[float] = [0.45, 1.0]
const DUST := 170
const SKID := 80
const SOLE := Vector2(0.0, 0.5)
const GROOVE_STEPS := 6
const RIPPLE := 118.0

var _runners: Array[SandFigure] = []
var _start := Vector2.ZERO


func impact_at() -> float:
	return RUN


func duration() -> float:
	return impact_at() + BRAKE


func stand_at() -> float:
	return STAND


func sound() -> int:
	return SoundBank.Sfx.SIG_DASH


## 器の絵は頼んでから出来上がるため、粒を拾うのはその後へ回す。
func prepare() -> void:
	SandForms.vessel_picture(card)
	StillBaker.later(SandForms.vessel.bind(card))


func open() -> void:
	var ground := stage.ground_at(from.y)
	var depth := 1.0 if ground == stage.own else FAR_DEPTH
	_start = from + START * Vector2(1.0, depth) * zoom
	var side := CardView.BOARD_ART_SIDE * zoom
	var shape := SandForms.vessel(card)
	for faint in FAINT:
		var runner := SandFigure.make(shape, side, colors, SOLE, Vector2.ZERO, side * 0.2)
		runner.modulate.a = faint
		keep(runner)
		_runners.append(runner)
	var dust := spray(DUST, Vector2(26, 5) * zoom, Vector2(-190, -110), Vector2(170, 110))
	dust.colors = ground.dust + colors
	dust.life = 0.42 * pace
	dust.gravity *= 0.55
	dust.size = 3.8
	stage.grains.trail(RUN * pace, _ran, dust)
	var track := PackedVector2Array()
	for i in GROOVE_STEPS + 1:
		track.append(_start.lerp(from, i / float(GROOVE_STEPS)))
	stage.traces.groove(ground, track, zoom)


func _ran(k: float) -> Vector2:
	return _start.lerp(from, 1.0 - pow(1.0 - k, 1.6))


func pose(t: float) -> void:
	for i in _runners.size():
		var runner := _runners[i]
		var late := LAGS[i]
		var braked := phase(t, RUN + late, 0.08)
		runner.gather = phase(t, late, 0.07)
		runner.position = _ran(phase(t, late, RUN))
		runner.rotation = lerpf(LEAN, TIP_BACK, braked)
		runner.blow_toward(Vector2(70.0, 0.0), 60.0)
		runner.loose = phase(t, RUN + late, 0.16)


func struck() -> void:
	var ground := stage.ground_at(from.y)
	stage.traces.ripple(ground, from, RIPPLE * zoom)
	var skid := spray(SKID, Vector2(22, 4) * zoom, Vector2(420, -170), Vector2(420, 150))
	skid.colors = ground.dust + colors
	skid.floor_y = from.y + 6.0
	skid.life = 0.5 * pace
	skid.size = 4.0
	stage.grains.burst(from, skid)
