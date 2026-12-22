extends SandMove
## ベルの設置(GameDesign.md 9章): 駒の頭上に砂が集まって鐘になり、左右に2度振れる。振れるたびに音の輪が
## 砂の面を走り、2度目の音が砂の筋になって対象へ届き、明るい波紋が広がる。

const FORM := 0.22
const SWING := 0.44
const FLY := 0.26
const SIDE := 104.0
const LIFT := 74.0
const TILT := 0.62
const TOP := Vector2(0.0, -0.46)
const RINGS: Array[float] = [118.0, 164.0]

var _bell: SandFigure
var _hung := Vector2.ZERO


func impact_at() -> float:
	return FORM + SWING + FLY


func duration() -> float:
	return impact_at() + 0.26


func top_extent() -> float:
	return (LIFT + SIDE * 0.5) * zoom


func open() -> void:
	_hung = from - Vector2(0.0, (LIFT + SIDE * 0.46) * zoom)
	_bell = figure(SIDE * zoom, _hung, from, TOP)
	var foot := from + Vector2(0.0, CardView.BOARD_ART_SIDE * 0.5 * zoom)
	for i in RINGS.size():
		ring(foot, RINGS[i] * zoom, FORM + SWING * (0.25 + 0.5 * i))
	for i in targets.size():
		var sound := spray(_share(90), Vector2(40, 20) * zoom, Vector2.ZERO, Vector2.ZERO)
		sound.life = FLY * pace
		sound.delay = (FORM + SWING * 0.72) * pace
		sound.size = 3.4
		var mouth := _hung + Vector2(0.0, SIDE * 0.9 * zoom)
		var lag := SWING * 0.25 * pace
		stage.grains.stream(mouth, targets[i], Vector2(44, 30) * zoom, 60.0, lag, sound)


func pose(t: float) -> void:
	_bell.gather = phase(t, 0.0, FORM * 1.2)
	var beat := phase(t, FORM, SWING)
	_bell.rotation = sin(beat * TAU * 2.0) * TILT * (1.0 - beat * 0.45)
	var gone := phase(t, FORM + SWING, FLY)
	_bell.blow_toward(Vector2(0.0, 24.0), 40.0)
	_bell.loose = gone


func struck() -> void:
	for i in targets.size():
		bless(i)
