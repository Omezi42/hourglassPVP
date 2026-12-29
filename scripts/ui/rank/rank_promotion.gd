class_name RankPromotion
extends Control
## 昇格の場面(GameDesign.md 28章「段位が変わったとき」)。日が砂で満ちて徽章が替わり、坂の器が次の段位まで登る。
## 結果の画面から出るときに見せ、終わりか2度目の押下で `finished` を出す。1度目の押下は動きを終わりまで進める。

signal finished

const APPEAR_SECONDS := 0.24
const FILL_AT := 0.3
const FILL_SECONDS := 0.7
const CLIMB_SECONDS := 0.62
const HOLD_SECONDS := 1.0
const SPARKS := 60
const SPARK_LIFT := Vector2(0.0, -150.0)
const SPARK_SPREAD := Vector2(150.0, 120.0)
const STEP_GRAINS := 30
const STEP_LIFT := Vector2(0.0, -90.0)
const STEP_SPREAD := Vector2(70.0, 50.0)
const GRAIN_SIZE := 3.5

var _change: RankChange
var _sand: SandScene
var _head: RankHead
var _slope: RankSlope
var _grains: SandGrains
var _tween: Tween
var _settled := false


func _init(change: RankChange) -> void:
	_change = change
	mouse_filter = Control.MOUSE_FILTER_STOP


func _ready() -> void:
	PortraitModal.watch(self, relayout)
	_build()
	_play()


## 向きが変わったら、終わりの形で組み直す。
func relayout() -> void:
	if _sand == null or size == Vector2(ScreenOrientation.base_size()):
		return
	_build()
	_settle()


func _build() -> void:
	for child in get_children():
		remove_child(child)
		child.queue_free()
	size = Vector2(ScreenOrientation.base_size())
	var portrait := ScreenOrientation.is_portrait()
	_sand = SandScene.new()
	add_child(_sand)
	_sand.show_pose(SandLand.pose(RankSlope.RISE_POSE), SandPalette.today(), size)
	_slope = RankSlope.new(RankSlope.RISE_POSE)
	_head = RankHead.new(true)
	_grains = SandGrains.new()
	var middle := Control.new()
	middle.mouse_filter = Control.MOUSE_FILTER_IGNORE
	middle.size = size
	middle.add_child(_slope.figure)
	_sand.slip_behind_front(middle)
	for part: CanvasItem in [_head, _slope, _grains]:
		add_child(part)
	_head.compose(portrait)
	_slope.compose(portrait)
	_head.show_standing(_change.full())
	_slope.show_standing(_change.before)


func _play() -> void:
	modulate.a = 0.0
	while not _sand.painted():
		await get_tree().process_frame
	_tween = create_tween().set_parallel()
	_tween.tween_property(self, "modulate:a", 1.0, APPEAR_SECONDS)
	_tween.tween_callback(SoundBank.play.bind(SoundBank.Sfx.RANK_FILL)).set_delay(FILL_AT)
	_head.fill(_tween, FILL_AT, FILL_SECONDS)
	var full := FILL_AT + FILL_SECONDS
	_head.swap(_change.after, _tween, full)
	_tween.tween_callback(SoundBank.play.bind(SoundBank.Sfx.RANK_UP)).set_delay(full)
	_tween.tween_callback(_spark).set_delay(full)
	_slope.climb(_change.after, _tween, full, CLIMB_SECONDS)
	for hop in RankSlope.HOPS:
		var at := full + CLIMB_SECONDS * (hop + 1) / RankSlope.HOPS
		_tween.tween_callback(_step).set_delay(at)
	_tween.tween_callback(_ring).set_delay(full + CLIMB_SECONDS)
	_tween.chain().tween_callback(_wait_out)


func _gui_input(event: InputEvent) -> void:
	var press := event as InputEventMouseButton
	if press == null or not press.pressed or press.button_index != MOUSE_BUTTON_LEFT:
		return
	accept_event()
	if _settled:
		_finish()
	elif _tween != null and _tween.get_total_elapsed_time() > APPEAR_SECONDS:
		_settle()


func _settle() -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()
	modulate.a = 1.0
	_head.settle(_change.after)
	_slope.show_standing(_change.after)
	_wait_out()


## 読める間を置いてから、自分で終わる。
func _wait_out() -> void:
	_settled = true
	_tween = create_tween()
	_tween.tween_interval(HOLD_SECONDS)
	_tween.tween_callback(_finish)


func _finish() -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_process(false)
	finished.emit()


## 替わった徽章から砂がこぼれる。
func _spark() -> void:
	var palette := SandPalette.today()
	var colors := [palette.sand_hi, palette.accent, palette.text]
	var radius := SandLand.disc_radius_of(RankSlope.RISE_POSE)
	var spray := SandGrains.spray(SPARKS, colors, Vector2.ONE * radius, SPARK_LIFT)
	spray.spread = SPARK_SPREAD
	spray.size = GRAIN_SIZE
	_grains.burst(_head.position, spray)


## 登りきった器の鳴り。
func _ring() -> void:
	SoundBank.play_form(_slope.figure.art_key, RankSlope.POUR.x)


func _step() -> void:
	SoundBank.play(SoundBank.Sfx.RANK_STEP)
	var palette := SandPalette.today()
	var colors := [palette.sand_hi, palette.sand_mid]
	var spray := SandGrains.spray(STEP_GRAINS, colors, Vector2(40.0, 4.0), STEP_LIFT)
	spray.spread = STEP_SPREAD
	spray.size = GRAIN_SIZE
	spray.floor_y = _slope.figure.position.y
	_grains.burst(_slope.figure.position, spray)
