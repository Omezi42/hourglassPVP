class_name CardPlaceFx
extends Control
## 場に出すとき、札が砂へ倒れてほどける演出(GameDesign.md 9章「場に出すときは、札が砂へ倒れてほどけ」)。
## 手元の札は、手札(`CardMatchHand`)が枠の上で器にほどくところまでを持ち、ここは浮いた高さから下ろす。
## 相手の札は、裏向きで降りて表へ返り、大きく開いて読ませてから、倒れてそのカードの砂の色の粒にほどける。
##
## 出した順に1枚ずつ見せる(`_jobs`)。見せている間は `busy()` が真になり、その駒の設置効果は
## `CardMatchEffectStrike` が持ち越して、`finished` で放つ(駒が立つより先に効果が飛ばないため)。
## 駒が砂から立ち上がる動き(固有の登場・重さ)は呼び出し側の `land` が持つ。

signal finished
## 相手の札が表へ返り始めた・砂へほどけた。
signal opened
signal unraveled

const CARRY_SECONDS := 0.20
const CARRY_ARC := 30.0
## くぼみの上で札が止まる高さと大きさ(駒の縮尺に対する割合)。
const SLOT_ABOVE := 70.0
const SLOT_SCALE := 0.92
## 砂へ倒れ込む。
const COLLAPSE_SECONDS := 0.10
const COLLAPSE_DROP := 66.0
const COLLAPSE_FLAT := 0.14
const GRAINS := 90
const GRAIN_AREA := Vector2(52, 8)
const GRAIN_THROW := Vector2(0, -170)
const GRAIN_SPREAD := Vector2(380, 180)
## 相手の札を見せる。
const DROP_SECONDS := 0.24
const TURN_AWAY_SECONDS := 0.10
const TURN_OPEN_SECONDS := 0.12
const OPEN_SCALE := 1.35
const HOLD_SECONDS := 0.55


class Job:
	extends RefCounted
	var view: CardView
	var card: CardData
	## 手元の札を枠の上まで運ばせる口。`func(done: Callable)` の形で、器になりきったら浮いている高さを
	## `done` へ渡す。無ければ相手の札として、中央で開いて見せる。
	var bring := Callable()
	## 相手の札が入ってくる側(画面の上の位置)。
	var from := Vector2.ZERO
	var face_scale := 1.0
	## 相手の札を開いて止める所。
	var center := Vector2.ZERO
	## 駒が場に現れる瞬間に呼ぶ。手から下ろした駒なら true(砂からは立ち上がらない)。
	var land := Callable()


## 砂粒と跡の道具(`CardMatchArrange` が渡す)。
var stage: SandStage

var _jobs: Array[Job] = []
var _playing := false
var _face: CardView
var _back: PaintedShape
var _tween: Tween


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func busy() -> bool:
	return _playing


func play(job: Job) -> void:
	job.view.modulate.a = 0.0
	job.view.art_layer.rise = 0.0
	job.view.feet.grow(0.0)
	_jobs.append(job)
	if not _playing:
		_next()


## 対局を離れる・やり直すとき。駒を見える状態へ戻して止める。
func stop() -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()
	for job in _jobs:
		job.view.modulate.a = 1.0
		job.view.art_layer.rise = 1.0
		job.view.feet.grow(1.0)
	_jobs.clear()
	_clear_face()
	_playing = false


func _next() -> void:
	if _jobs.is_empty():
		_playing = false
		finished.emit()
		return
	_playing = true
	var job := _jobs[0]
	if job.bring.is_valid():
		job.bring.call(_set_down.bind(job))
		return
	_face = _make_face(job.card)
	_tween = create_tween()
	_open(job)
	_carry(job)


## 手元の札が枠の上で器になった。浮いた高さ `lift`(画面の上)から、くぼみへ下ろす。
func _set_down(lift: float, job: Job) -> void:
	if _jobs.is_empty() or _jobs[0] != job:
		return
	job.view.modulate.a = 1.0
	var weight := CardUnitFx.weight_for_cost(job.card.cost)
	job.view.motion.play_set_down(weight, lift / job.view.base_scale)
	_tween = create_tween()
	_tween.tween_interval(CardUnitFx.set_down_seconds(lift / job.view.base_scale))
	_tween.tween_callback(func() -> void: job.land.call(true))
	_tween.tween_interval(CardUnitFx.SQUASH_SECONDS)
	_tween.tween_callback(_done)


func _done() -> void:
	_jobs.pop_front()
	_next()


## 相手の札: 裏向きで降り、表へ返りながら開いて止まる。
func _open(job: Job) -> void:
	_face.visible = false
	_back = PaintedShape.new(_paint_back)
	add_child(_back)
	var shown := CardView.HAND_SIZE_PX * job.face_scale
	var outside := Vector2(job.center.x, -shown.y)
	if job.from.y > job.center.y:
		outside.y = CardMatchLayout.current().screen_size.y + shown.y
	_back.position = outside
	_back.scale = Vector2.ONE * job.face_scale
	_tween.tween_property(_back, "position", job.center, DROP_SECONDS).set_trans(Tween.TRANS_SINE)
	_tween.tween_property(_back, "scale:x", 0.0, TURN_AWAY_SECONDS)
	_tween.tween_callback(
		func() -> void:
			_back.visible = false
			_face.visible = true
			opened.emit()
	)
	_tween.tween_method(
		func(k: float) -> void:
			_put(job.center, Vector2(k, 1.0) * job.face_scale * lerpf(1.0, OPEN_SCALE, k)),
		0.0,
		1.0,
		TURN_OPEN_SECONDS
	)
	_tween.tween_interval(HOLD_SECONDS)


## くぼみの上へ運び、砂へ倒れ込んでほどける。
func _carry(job: Job) -> void:
	var size_from := job.face_scale * OPEN_SCALE
	var foot := job.view.motion.foot()
	var zoom := job.view.base_scale * SLOT_SCALE
	var above := foot - Vector2(0.0, SLOT_ABOVE * job.view.base_scale)
	_tween.tween_method(
		func(k: float) -> void:
			var arc := Vector2(0.0, CARRY_ARC * sin(k * PI))
			var at := job.center.lerp(above, smoothstep(0.0, 1.0, k)) - arc
			_put(at, Vector2.ONE * lerpf(size_from, zoom, k)),
		0.0,
		1.0,
		CARRY_SECONDS
	)
	_tween.tween_method(
		func(k: float) -> void:
			var fall := k * k
			_put(
				above + Vector2(0.0, COLLAPSE_DROP * job.view.base_scale * fall),
				Vector2(zoom, lerpf(zoom, COLLAPSE_FLAT, fall))
			),
		0.0,
		1.0,
		COLLAPSE_SECONDS
	)
	_tween.tween_callback(_unravel.bind(job))
	_tween.tween_interval(CardUnitFx.land_duration(CardUnitFx.weight_for_cost(job.card.cost)))
	_tween.tween_callback(_done)


## 札がそのカードの砂にほどけ、器が立ち上がり始める。
func _unravel(job: Job) -> void:
	unraveled.emit()
	_clear_face()
	var foot := job.view.motion.foot()
	var zoom := job.view.base_scale
	var tone := SandPalette.of(HourglassForms.sand_color(job.card.art_key()))
	var colors := [tone.sand_hi, tone.sand_mid, job.view.ground.dust[0]]
	var how := SandGrains.spray(GRAINS, colors, GRAIN_AREA * zoom, GRAIN_THROW)
	how.spread = GRAIN_SPREAD
	how.life = 0.55
	how.size = 3.6
	how.floor_y = foot.y + 4.0
	stage.grains.burst(foot, how)
	job.view.modulate.a = 1.0
	job.land.call(false)


## 札の中心を `at` に置く。
func _put(at: Vector2, zoom: Vector2) -> void:
	_face.position = at - _face.size * 0.5
	_face.scale = zoom


func _paint_back(shape: PaintedShape) -> void:
	var rect := Rect2(-CardView.HAND_SIZE_PX * 0.5, CardView.HAND_SIZE_PX)
	var back := CardFaceArt.back_picture(rect.size, rect.size.x * _back.scale.y)
	shape.draw_texture_rect(back, CardFaceArt.picture_rect(rect), false)


func _make_face(card: CardData) -> CardView:
	var face := CardView.new()
	face.mode = CardView.Mode.HAND
	face.card = card
	face.size = CardView.HAND_SIZE_PX
	face.pivot_offset = face.size * 0.5
	face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(face)
	return face


func _clear_face() -> void:
	for part: Node in [_face, _back]:
		if part != null and is_instance_valid(part):
			part.queue_free()
	_face = null
	_back = null
