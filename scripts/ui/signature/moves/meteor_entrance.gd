extends SandMove
## ミーティアの登場(GameDesign.md 9章): 右上の空から砂の岩が尾を引いて斜めに落ち、足元へ突き刺さって砕け、
## 砂丘が揺れて砂が大きく跳ねる。跳ねた砂の中から器が立つ。

const FALL := 0.32
const SETTLE := 0.46
const SKY := Vector2(250.0, -430.0)
const SIDE := 92.0
const TURN := 2.6
const TAIL := 190
const CROWN := 26

var _rock: SandFigure


func impact_at() -> float:
	return FALL


func duration() -> float:
	return impact_at() + SETTLE


func stand_at() -> float:
	return FALL


func heavy_land() -> bool:
	return true


func sound() -> int:
	return SoundBank.Sfx.SIG_METEOR


func open() -> void:
	_rock = figure(SIDE * zoom, _spot(0.0), _spot(0.0))
	var tail := spray(TAIL, Vector2(34, 34) * zoom, SKY * 0.5, Vector2(70, 70))
	tail.gravity *= 0.1
	tail.life = 0.34 * pace
	tail.size = 4.2
	stage.grains.trail(FALL * pace, _spot, tail)


func _spot(k: float) -> Vector2:
	return from + SKY * zoom * (1.0 - k * k) - Vector2(0.0, SIDE * 0.25 * zoom)


func pose(t: float) -> void:
	var fall := phase(t, 0.0, FALL)
	_rock.gather = phase(t, 0.0, 0.08)
	_rock.position = _spot(fall)
	_rock.rotation = -TURN * (1.0 - fall)
	_rock.blow_toward(Vector2(-20.0, -30.0), 120.0)
	_rock.loose = phase(t, impact_at(), 0.16)


func struck() -> void:
	var foot := from
	var ground := stage.ground_at(foot.y)
	stage.traces.ripple(ground, foot, 170.0 * zoom)
	for i in CROWN:
		var way := Vector2.from_angle(PI + PI * (i + 0.5) / CROWN)
		var jet := spray(9, Vector2(16, 5), way * Vector2(560, 470), Vector2(70, 90))
		jet.floor_y = foot.y + 14.0 * absf(way.y)
		jet.life = 0.7 * pace
		jet.size = 4.0
		stage.grains.burst(foot, jet)
