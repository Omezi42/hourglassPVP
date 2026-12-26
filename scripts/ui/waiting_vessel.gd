class_name WaitingVessel
extends Control
## 相手を待つあいだ画面に立つ砂時計(GameDesign.md 11章)。ランクマッチの待機画面・待機の帯では砂が落ち続け、落ちきると返る。
## ルームマッチでは止まったまま、入口の板から席の板へ乗り換える(`ride()`)。相手が決まると、対局の前の場面(`MeetingSpot`)へ滑る。原点は足元の中央。

## 返してから次に返すまで。返る動きを含む。
const CYCLE_SECONDS := 6.0
const TURN_SECONDS := 0.24
const SHADOW := Vector2(0.42, 0.035)
const SHADOW_ALPHA := 0.6
const SLIDE_SECONDS := 0.46

var _vessel := HourglassVessel.new()
var _shade := PaintedShape.new(_paint_shade)
var _tall := 0.0
var _clock := 0.0
## 上と下の部屋の砂。
var _sand := Vector2.RIGHT
var _tween: Tween
var _running := false
## 乗っている板と、その上での揺れ・浮き。
var _plank: SinkSlab
var _rider: PlankRider
var _swing := GlassSwing.new()
var _dust: SandGrains


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_shade)
	add_child(_vessel)
	set_process(false)


## `foot` に高さ `tall` で立つ。あとで `grows_to` まで大きくなるときは、ぼけないようその細かさで描いておく。
func stand(foot: Vector2, tall: float, grows_to := 0.0) -> void:
	_stop()
	position = foot
	scale = Vector2.ONE
	_tall = tall
	var pixels := maxf(tall, grows_to) * ScreenOrientation.pixel_scale()
	_vessel.show_form(MeetingSpot.VESSEL, tall, pixels)
	_shade.modulate.a = 1.0
	_shade.repaint()
	_lean_on(0.0, 0.0, 0.0)
	_pour()


## 押し込める板 `plank` の、画面の横の位置 `foot_x` に乗る。板と一緒に沈み、離すと跳ねて着く。
## ほかの板に乗っていたら、そこから降りる。
func ride(plank: SinkSlab, foot_x: float) -> void:
	if _plank != plank:
		if _plank == null:
			_dust = SandGrains.new()
			add_child(_dust)
		else:
			_plank.felt.disconnect(_on_plank_felt)
			_plank.let_off(_rider)
		_plank = plank
		_rider = plank.carry()
		_rider.shook.connect(_on_shook)
		_rider.landed.connect(func() -> void: GlassSwing.kick(_dust, Vector2.ZERO, _tall))
		plank.felt.connect(_on_plank_felt)
	_rider.at = plank.share_at(foot_x)


## 砂を落とし始める(`false` でその場に止める)。
func run(on: bool) -> void:
	if on and not _running:
		_clock = 0.0
		_sand = Vector2.RIGHT
	_set_running(on)
	_pour()


## 砂を `sand` で止めておく。
func hold(sand: Vector2) -> void:
	_set_running(false)
	_sand = sand
	_pour()


## 対局の前の場面の、`seat` の場所へ滑る。`at_once` なら動かさずにそこへ置く。
func meet(spot: MeetingSpot, at_once: bool, seat := 0) -> void:
	_set_running(false)
	slide(spot.foot(seat), spot.height, at_once, 0.0)
	if at_once:
		hold(MeetingSpot.SAND)
		return
	var from := _sand
	_tween.tween_method(
		func(gone: float) -> void: hold(from.lerp(MeetingSpot.SAND, gone)), 0.0, 1.0, SLIDE_SECONDS
	)


## 別の場所へ滑る。`shade` は着いた先の影の濃さ(砂に埋まる場所では 0)。
func slide(foot: Vector2, tall: float, at_once: bool, shade := 1.0) -> void:
	_stop()
	var goal := Vector2.ONE * tall / _tall
	if at_once:
		position = foot
		scale = goal
		_shade.modulate.a = shade
		_lean_on(0.0, 0.0, 0.0)
		return
	_tween = create_tween().set_parallel().set_ease(Tween.EASE_IN_OUT).set_trans(Tween.TRANS_CUBIC)
	_tween.tween_property(self, "position", foot, SLIDE_SECONDS)
	_tween.tween_property(self, "scale", goal, SLIDE_SECONDS)
	_tween.tween_property(_shade, "modulate:a", shade, SLIDE_SECONDS)
	for part: CanvasItem in [_vessel, _shade]:
		_tween.tween_property(part, "position:y", 0.0, SLIDE_SECONDS)
		_tween.tween_property(part, "rotation", 0.0, SLIDE_SECONDS)


func _is_sliding() -> bool:
	return _tween != null and _tween.is_valid()


func _stop() -> void:
	if _is_sliding():
		_tween.kill()


func _on_shook(speed: float) -> void:
	_swing.speed += speed
	set_process(true)


func _on_plank_felt() -> void:
	if not _is_sliding():
		_lean_on(_plank.drop_of(_rider), _rider.lean, _plank.rotation)


## 足元が `drop` だけ下がった板の上で、`lean` だけ傾く。影は板に付いたまま残る。
func _lean_on(drop: float, lean: float, slope: float) -> void:
	_vessel.position.y = drop
	_vessel.rotation = lean
	_shade.position.y = drop + (_rider.air if _rider != null else 0.0)
	_shade.rotation = slope


func _set_running(on: bool) -> void:
	_running = on
	_swing.settle()
	set_process(on)


func _process(delta: float) -> void:
	if not _running:
		_swing.advance(delta)
		if _swing.is_still():
			_swing.settle()
			set_process(false)
		_pour()
		return
	_clock = fmod(_clock + delta, CYCLE_SECONDS)
	var gone := clampf(_clock / (CYCLE_SECONDS - TURN_SECONDS), 0.0, 1.0)
	_sand = Vector2(1.0 - gone, gone)
	_pour()


func _pour() -> void:
	var turned := (_clock - (CYCLE_SECONDS - TURN_SECONDS)) / TURN_SECONDS
	if not _running:
		_vessel.pour(_sand.x, _sand.y, _swing.lean())
	elif turned > 0.0:
		_vessel.pour(_sand.x, _sand.y, PI * smoothstep(0.0, 1.0, turned))
	else:
		_vessel.pour(_sand.x, _sand.y, 0.0, 1.0)


func _paint_shade(shape: PaintedShape) -> void:
	var shade := Color(SandPalette.today().plate_low, SHADOW_ALPHA)
	UiKit.glow(shape.get_canvas_item(), Vector2.ZERO, SHADOW * _tall, shade)
