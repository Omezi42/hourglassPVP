extends SandMove
## スウォームの設置(GameDesign.md 9章): 駒から砂の羽虫が群れになって湧き、渦を巻きながら相手の体力の溝へ
## 押し寄せて、当たった順に砂へ戻る。

const TAKEOFF := 0.20
const CROSS := 0.46
const BEES := 10
const SIDE := 58.0
const LIFT := 60.0
const ORBIT := Vector2(128.0, 70.0)
const TURNS := 1.5
const FLAP := 58.0
const LAST := 0.12
const TRAIL := 9

var _bees: Array[SandFigure] = []
var _seeds: Array[Vector3] = []


func impact_at() -> float:
	return TAKEOFF + CROSS


func duration() -> float:
	return impact_at() + LAST + 0.12


func prepare() -> void:
	SandShape.of(card, SandShape.COARSE)


func open() -> void:
	var random := RandomNumberGenerator.new()
	random.seed = BEES
	var shape := SandShape.of(card, SandShape.COARSE)
	for i in BEES:
		var side := SIDE * zoom * random.randf_range(0.7, 1.15)
		var bee := SandFigure.make(shape, side, colors, Vector2.ZERO, Vector2.ZERO, side * 0.4)
		keep(bee)
		_bees.append(bee)
		_seeds.append(Vector3(random.randf(), random.randf(), random.randf()))
		var dust := spray(TRAIL, Vector2(10, 10), Vector2.ZERO, Vector2(30, 30))
		dust.gravity *= 0.12
		dust.life = 0.32 * pace
		dust.size = 2.4
		stage.grains.trail((CROSS + TAKEOFF) * pace, _path.bind(i), dust)


func _path(k: float, index: int) -> Vector2:
	return _at(k * (TAKEOFF + CROSS), index)


func _at(t: float, index: int) -> Vector2:
	var seed := _seeds[index]
	var up := ease(phase(t, TAKEOFF * 0.5 * seed.x, TAKEOFF), 0.5)
	var go := phase(t, TAKEOFF * 0.7 + LAST * seed.y, CROSS)
	var along := go * go * (3.0 - 2.0 * go)
	var hub := (from - Vector2(0.0, LIFT * zoom)).lerp(targets[0], along)
	var angle := TAU * (seed.z + t * TURNS / (TAKEOFF + CROSS))
	var wide := ORBIT * zoom * (0.45 + 0.55 * seed.x) * (1.0 - along * 0.6)
	var spot := hub + Vector2(cos(angle), sin(angle)) * wide
	spot += Vector2(sin(t * 31.0 + index), cos(t * 27.0 + index * 2.0)) * 3.0
	return from.lerp(spot, up)


func pose(t: float) -> void:
	for i in _bees.size():
		var bee := _bees[i]
		var here := _at(t, i)
		var ahead := _at(t + 0.02, i) - here
		bee.position = here
		bee.rotation = lerp_angle(bee.rotation, ahead.angle() + PI * 0.5, 0.35)
		bee.scale = Vector2(0.80 + 0.20 * absf(sin(t * FLAP + i)), 1.0)
		bee.gather = phase(t, TAKEOFF * 0.5 * _seeds[i].x, 0.12)
		var arrived := TAKEOFF * 0.7 + LAST * _seeds[i].y + CROSS
		bee.loose = phase(t, arrived - 0.02, 0.12)


func struck() -> void:
	strike(0, Vector2(0.0, 40.0))
