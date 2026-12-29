extends SandMove
## 砂嵐(GameDesign.md 9章): 札の砂が相手の列の端へ流れ、つむじ風の柱になって列を左から右へ渡る。
## 柱が通り過ぎた駒から順に砂が落ちる。

const GATHER := 0.18
const CROSS := 0.66
const MARGIN := 96.0
const HEIGHT := 168.0
const WAIST := Vector2(10.0, 54.0)
const GRAINS := 820
const GRAIN := 2.7
const LEAN := 0.16
const SKIRT := 90

var _whirl: SandWhirl
var _start := Vector2.ZERO
var _end := Vector2.ZERO


func impact_at() -> float:
	return GATHER + CROSS


func duration() -> float:
	return impact_at() + 0.24


func prepare() -> void:
	pass


func reaches(index: int, t: float) -> bool:
	return _spot(t).x >= targets[index].x


func open() -> void:
	_start = Vector2(INF, 0.0)
	_end = Vector2(-INF, 0.0)
	for foot in feet:
		_start = Vector2(minf(_start.x, foot.x), foot.y)
		_end = Vector2(maxf(_end.x, foot.x), foot.y)
	_start.x -= MARGIN * zoom
	_end.x += MARGIN * zoom
	_whirl = SandWhirl.make(GRAINS, colors, HEIGHT * zoom, WAIST * zoom, GRAIN)
	keep(_whirl)
	var feed := spray(150, CardView.HAND_SIZE_PX * 0.5, Vector2.ZERO, Vector2.ZERO)
	feed.life = GATHER * 1.2 * pace
	stage.grains.stream(from, _start - Vector2(0, 40), Vector2(40, 60), 50.0, 0.06 * pace, feed)
	var skirt := spray(SKIRT, Vector2(50, 6) * zoom, Vector2(-120, -130), Vector2(220, 120))
	skirt.floor_y = _start.y
	stage.grains.trail(impact_at() * pace, _swept, skirt)


func _swept(k: float) -> Vector2:
	return _spot(k * impact_at())


func _spot(t: float) -> Vector2:
	return _start.lerp(_end, ease(phase(t, GATHER, CROSS), -1.35))


func pose(t: float) -> void:
	_whirl.position = _spot(t)
	_whirl.rotation = LEAN * sin(phase(t, GATHER, CROSS) * PI)
	_whirl.turn(t, ease(phase(t, 0.04, GATHER), 0.5), 1.0 - phase(t, impact_at(), 0.2))
