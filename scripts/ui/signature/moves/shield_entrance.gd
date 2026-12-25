extends SandMove
## シールドの登場(GameDesign.md 9章): 駒の手前の砂が盛り上がり、砂の盾が地面から突き上がって立ちはだかる。
## 立ちきった所で足元の砂が左右へ押し分けられ、ひと呼吸おいて崩れ、駒の足元へ積もる。

const RISE := 0.24
const HOLD := 0.24
const CRUMBLE := 0.30
const SIDE := 148.0
## 盾の先が砂に埋まっている深さと、駒より手前に立つぶん。
const BURIED := 10.0
const POINT := Vector2(0.0, 0.5)
const LOW := 0.12
const SWELL := 90
const PUSH := 46
const PUSH_SPEED := 470.0
const RIPPLE := 126.0
const JOLT := 5.0
## 崩れた砂が足元に作る低い土手。半幅と高さ、盛り上がった後に残る秒と沈む秒。
const BANK := Vector2(86.0, 20.0)
const BANK_HOLD := 0.16
const BANK_SINK := 0.40

var _shield: SandFigure
var _foot := Vector2.ZERO
var _piled := false


func impact_at() -> float:
	return RISE


func duration() -> float:
	return impact_at() + HOLD + CRUMBLE


func sound() -> int:
	return SoundBank.Sfx.SIG_SHIELD


func open() -> void:
	_foot = from + Vector2(0.0, BURIED * zoom)
	_shield = figure(SIDE * zoom, _foot, _foot, POINT)
	var ground := stage.ground_at(from.y)
	var swell := spray(SWELL, Vector2(SIDE * 0.42, 4.0) * zoom, Vector2(0, -190), Vector2(110, 90))
	swell.colors = ground.dust + colors
	swell.floor_y = _foot.y + 2.0
	swell.life = 0.45 * pace
	stage.grains.trail(RISE * 0.8 * pace, func(_k: float) -> Vector2: return _foot, swell)


func pose(t: float) -> void:
	_shield.gather = 0.35 + 0.65 * phase(t, 0.0, RISE * 0.7)
	var up := back_out(phase(t, 0.02, RISE - 0.02))
	_shield.scale = Vector2(lerpf(0.82, 1.0, minf(up, 1.0)), lerpf(LOW, 1.0, up))
	var jolt := phase(t, impact_at(), 0.12)
	_shield.position = _foot + Vector2(0.0, JOLT * zoom * sin(jolt * PI))
	_shield.blow_toward(Vector2.ZERO, SIDE * 0.55 * zoom)
	_shield.loose = phase(t, impact_at() + HOLD, CRUMBLE)
	if t >= impact_at() + HOLD and not _piled:
		_piled = true
		_pile_up()


## 土手は演出が終わった後も少し残り、自分で沈む。
func _pile_up() -> void:
	var bank := stage.traces.heap(
		stage.ground_at(from.y), _foot + Vector2(0.0, BURIED * zoom), BANK.x * zoom, BANK.y * zoom
	)
	var tween := bank.create_tween()
	tween.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(bank, "rise", 1.0, CRUMBLE * pace)
	tween.tween_interval(BANK_HOLD * pace)
	tween.tween_property(bank, "rise", 0.0, BANK_SINK * pace)
	tween.tween_callback(bank.queue_free)


func struck() -> void:
	var ground := stage.ground_at(from.y)
	stage.traces.ripple(ground, _foot, RIPPLE * zoom)
	for way: float in [-1.0, 1.0]:
		var speed := Vector2(way * PUSH_SPEED, -120.0)
		var push := spray(PUSH, Vector2(14, 4) * zoom, speed, Vector2(260, 110))
		push.colors = ground.dust
		push.floor_y = _foot.y + 4.0
		push.life = 0.45 * pace
		push.size = 3.8
		stage.grains.burst(_foot + Vector2(way * SIDE * 0.3 * zoom, 0.0), push)
