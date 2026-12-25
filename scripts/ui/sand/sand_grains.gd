class_name SandGrains
extends MultiMeshInstance2D
## 砂粒(Architecture.md 10.24節)。飛んで落ちる粒(`burst` / `trail`)と、行き先のある粒(`stream`)の2種だけ。
## 対局と画面の演出は、すべてこれと器(`HourglassVessel`)と砂の跡(`SandTraces`)で描く。
##
## 1粒ごとの動きは頂点のシェーダーが計算する。出すときに値を1度詰めるだけで、毎コマの仕事は時計を進めるだけ。
## 出る時刻も1粒ずつ持つため、続けて出す粒も最初にまとめて詰める(コマの速さで粒の数が変わらない)。

const SHADER := preload("res://resources/shaders/sand/grains.gdshader")
## 同時に出す上限。超えたら古い粒から消える。
const GRAIN_LIMIT := 1600
const NO_FLOOR := 1.0e5
const FLOOR_SCATTER := Vector2(-5.0, 7.0)
const LIFE_SCATTER := Vector2(0.6, 1.2)
const SIZE_SCATTER := Vector2(0.6, 1.3)
const LIFT_SCATTER := Vector2(0.6, 1.3)
const TIME_SCATTER := Vector2(0.85, 1.15)
const PATH_SWAY := 30.0
## 着地の時刻を求める二分探索の回数。
const LANDING_STEPS := 8
## 空気の重さ。シェーダーと同じ値。
const DRAG := 1.6
## 時計をこの秒数で0へ戻す(大きくなりすぎると、粒の時刻が粗くなるため)。
const CLOCK_LIMIT := 600.0

var _clock := 0.0
## いちばん遅くまで残る粒が消える時刻。
var _until := 0.0
var _next := 0
var _rng := RandomNumberGenerator.new()
var _paint := ShaderMaterial.new()


## 粒1種類ぶんの出し方。
class Spray:
	extends RefCounted
	var count := 0
	## 出る範囲(中心から縦横の幅)。
	var area := Vector2.ZERO
	var velocity := Vector2.ZERO
	var spread := Vector2.ZERO
	var colors: Array = []
	var life := 0.6
	var gravity := 900.0
	var size := 3.0
	## これより下へは落ちない高さ。
	var floor_y := NO_FLOOR
	## 出し始めるまでの秒数。
	var delay := 0.0


func _init() -> void:
	_rng.seed = 7
	_paint.shader = SHADER
	material = _paint
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_2D
	multimesh.use_colors = true
	multimesh.use_custom_data = true
	multimesh.mesh = quad
	multimesh.instance_count = GRAIN_LIMIT
	# 確保しただけの置き場には、前に描いた物の値が残っている
	clear()


## 隠れた画面は丸ごと止まる。止まった粒が、戻ったときに続きから飛ばないようにする。
func _notification(what: int) -> void:
	if what == NOTIFICATION_DISABLED and visible:
		clear()


static func spray(count: int, colors: Array, area: Vector2, velocity: Vector2) -> Spray:
	var made := Spray.new()
	made.count = count
	made.colors = colors
	made.area = area
	made.velocity = velocity
	return made


## `at` から一度に散らす。
func burst(at: Vector2, how: Spray) -> void:
	for i in how.count:
		_throw(at, how, 0.0)


## `duration` のあいだ続けて散らす。`at` は進み(0〜1)から出る位置を返す。
func trail(duration: float, at: Callable, how: Spray) -> void:
	for i in how.count:
		var progress := (float(i) + _rng.randf()) / float(how.count)
		_throw(at.call(progress), how, duration * progress)


## `from` から `to` へ、山なりに流す。`lag` は出る時刻のばらつき。
func stream(
	from: Vector2, to: Vector2, to_area: Vector2, lift: float, lag: float, how: Spray
) -> void:
	for i in how.count:
		var start := from + _scatter(how.area)
		var goal := to + _scatter(to_area)
		var middle := (start + goal) * 0.5
		middle += Vector2(_rng.randf_range(-PATH_SWAY, PATH_SWAY), -lift * _between(LIFT_SCATTER))
		var born := _clock + how.delay + _rng.randf() * lag
		var time := how.life * _between(TIME_SCATTER)
		var more := Color(goal.x, goal.y, how.size * _between(SIZE_SCATTER), 1.0)
		_put(Transform2D(middle, Vector2(born, time), start), _pick(how.colors), more, born + time)


## 出ている粒をすべて消す。
func clear() -> void:
	for i in GRAIN_LIMIT:
		multimesh.set_instance_custom_data(i, Color(0.0, 0.0, 0.0, 0.0))
	_until = 0.0
	_clock = 0.0
	visible = false
	set_process(false)


func _throw(at: Vector2, how: Spray, delay: float) -> void:
	var start := at + _scatter(how.area)
	var speed := how.velocity
	speed += Vector2(_rng.randfn(0.0, 0.5), _rng.randfn(0.0, 0.5)) * how.spread
	var life := how.life * _between(LIFE_SCATTER)
	var landing := life
	if how.floor_y < NO_FLOOR:
		landing = _landing(
			start.y, speed.y, how.gravity, how.floor_y + _between(FLOOR_SCATTER), life
		)
	var born := _clock + how.delay + delay
	var more := Color(life, landing, how.size * _between(SIZE_SCATTER), 0.0)
	_put(
		Transform2D(speed, Vector2(born, how.gravity), start), _pick(how.colors), more, born + life
	)


func _put(motion: Transform2D, color: Color, more: Color, end: float) -> void:
	multimesh.set_instance_transform_2d(_next, motion)
	multimesh.set_instance_color(_next, color)
	multimesh.set_instance_custom_data(_next, more)
	_next = (_next + 1) % GRAIN_LIMIT
	_until = maxf(_until, end)
	if not visible:
		visible = true
		var here := get_global_transform()
		var place := Vector4(here.x.x, here.y.y, here.origin.x, here.origin.y)
		_paint.set_shader_parameter("place", place)
		set_process(true)


## 床へ着くまでの秒数。シェーダーの落ち方(`flown()`)と同じ式で求める。
func _landing(from: float, speed: float, gravity: float, floor_y: float, life: float) -> float:
	if from >= floor_y:
		return 0.0
	if from + _fallen(speed, gravity, life) < floor_y:
		return life
	var low := 0.0
	var high := life
	for i in LANDING_STEPS:
		var middle := (low + high) * 0.5
		if from + _fallen(speed, gravity, middle) < floor_y:
			low = middle
		else:
			high = middle
	return high


func _fallen(speed: float, gravity: float, time: float) -> float:
	var slowed := (1.0 - exp(-DRAG * time)) / DRAG
	return speed * slowed + gravity / DRAG * (time - slowed)


func _process(delta: float) -> void:
	_clock += delta
	_paint.set_shader_parameter("clock", _clock)
	if _clock <= _until:
		return
	visible = false
	set_process(false)
	if _clock > CLOCK_LIMIT:
		clear()


func _scatter(area: Vector2) -> Vector2:
	return Vector2(_rng.randf_range(-1.0, 1.0), _rng.randf_range(-1.0, 1.0)) * area


func _between(limits: Vector2) -> float:
	return _rng.randf_range(limits.x, limits.y)


func _pick(colors: Array) -> Color:
	return colors[_rng.randi() % colors.size()]
