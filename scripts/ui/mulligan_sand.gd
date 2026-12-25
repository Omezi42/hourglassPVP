class_name MulliganSand
extends Control
## マリガンで札が立つ砂の稜線(GameDesign.md 9章)。札の段ごとに砂の面を1枚敷き、札はその後ろへ足元を埋めて立つ。
## 引き直す札は、この砂へ沈む。

## 稜線を、札の下端からどれだけ上に置くか(足元を埋める深さ)。
const BURY := 5.0
const DRIFTS: Array[Vector3] = [Vector3(0.10, 12.0, 0.22), Vector3(0.93, 16.0, 0.20)]
const PUFF_COUNT := 26
const PUFF_LIFT := Vector2(0.0, -110.0)
const PUFF_SPREAD := Vector2(90.0, 80.0)
const PUFF_SIZE := 3.6
const PUFF_LIFE := 0.55

var _scene := SandScene.new()
var _grains := SandGrains.new()
var _rows: Array[Control] = []
var _ridges: Array[float] = []
var _pose := SandPose.new()
## 1で定位置、0で画面の下。
var _raised := 1.0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_scene.bare = true
	add_child(_scene)
	add_child(_grains)


## 札の段の下端の高さに合わせて砂を敷く。
func lay(area: Vector2, row_bottoms: Array[float], pattern_scale: float) -> void:
	size = area
	_ridges.clear()
	_pose = SandPose.new()
	_pose.pattern_scale = pattern_scale
	for i in row_bottoms.size():
		var front := SandFront.new()
		front.tone = SandFront.Tone.WARM
		front.top = row_bottoms[i] - BURY
		var below: float = row_bottoms[i + 1] if i + 1 < row_bottoms.size() else area.y
		front.bottom = below + SandScene.RISE
		for drift in DRIFTS:
			front.drifts.append(Vector3(drift.x * area.x, drift.y, drift.z * area.x))
		_pose.fronts.append(front)
		_ridges.append(front.top)
	dye()
	while _rows.size() < row_bottoms.size():
		var row := Control.new()
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_rows.append(row)
	for i in row_bottoms.size():
		_scene.slip_behind_front(_rows[i], i)
	raise(_raised)


## その日の砂の色で塗る。色が変わっていなければ何もしない。
func dye() -> void:
	_scene.show_pose(_pose, SandPalette.today(), size)


## 札を足す先。その段の砂の面の後ろ、1つ奥の段の砂の面の手前に描かれる。
func row(index: int) -> Control:
	return _rows[index]


func ground(index: int) -> SandGround:
	var front := _pose.fronts[index]
	return SandGround.of(front, SandPalette.today(), size.y, _pose.pattern_scale)


## 沈む札の足元の砂。砂の面より手前、舞う粒より奥に描く。
func add_sink(sink: MulliganSink) -> void:
	add_child(sink)
	move_child(sink, _grains.get_index())


## 砂の面を下からせり上げる / 沈める。
func raise(amount: float) -> void:
	_raised = amount
	for i in _pose.fronts.size():
		var front := _pose.fronts[i]
		var rest := front.top - SandScene.RISE * _pose.pattern_scale
		var depth := size.y - rest
		_scene.front_layer(i).position.y = rest + depth * (1.0 - amount)


## 札の足元から砂を上げる。
func puff(x: float, width: float, index: int) -> void:
	var palette := SandPalette.today()
	var colors := [palette.warm[0], palette.warm[0].lightened(0.25), palette.warm[1]]
	var spray := SandGrains.spray(PUFF_COUNT, colors, Vector2(width, 4.0), PUFF_LIFT)
	spray.spread = PUFF_SPREAD
	spray.size = PUFF_SIZE
	spray.life = PUFF_LIFE
	spray.floor_y = _ridges[index] + BURY
	_grains.burst(Vector2(x, _ridges[index]), spray)


func settle() -> void:
	_grains.clear()
	raise(1.0)
