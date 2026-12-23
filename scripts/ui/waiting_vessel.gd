class_name WaitingVessel
extends Control
## ランクマッチの待機画面で日の前に立つ砂時計(GameDesign.md 11章)。砂が落ち続け、落ちきると返る。原点は足元の中央。
## 相手が決まると、砂の具合を対局の前の場面(`MeetingSpot.SAND`)へ寄せながらそこへ滑る。

## 返してから次に返すまで。返る動きを含む。
const CYCLE_SECONDS := 6.0
const TURN_SECONDS := 0.24
const FULL := 1.0
const SHADOW := Vector2(0.42, 0.035)
const SHADOW_ALPHA := 0.6
const SLIDE_SECONDS := 0.46

var _vessel := HourglassVessel.new()
var _shade := PaintedShape.new(_paint_shade)
var _tall := 0.0
var _clock := 0.0
var _tween: Tween


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_shade)
	add_child(_vessel)
	set_process(false)


## `foot` に高さ `tall` で立つ。
func stand(foot: Vector2, tall: float) -> void:
	_stop()
	position = foot
	scale = Vector2.ONE
	_tall = tall
	_vessel.show_form(MeetingSpot.VESSEL, tall, tall * ScreenOrientation.pixel_scale())
	_shade.modulate.a = 1.0
	_shade.repaint()
	_pour()


## 砂を落とし始める(`false` でその場に止める)。
func run(on: bool) -> void:
	if on and not is_processing():
		_clock = 0.0
	set_process(on)
	_pour()


## 相手が決まった場所へ滑る。`at_once` なら動かさずにそこへ置く。
func meet(spot: MeetingSpot, at_once: bool) -> void:
	set_process(false)
	_stop()
	var goal := Vector2.ONE * spot.height / _tall
	if at_once:
		position = spot.foot()
		scale = goal
		_shade.modulate.a = 0.0
		_vessel.pour(MeetingSpot.SAND.x, MeetingSpot.SAND.y)
		return
	var from := _shares()
	_tween = create_tween().set_parallel().set_ease(Tween.EASE_IN_OUT).set_trans(Tween.TRANS_CUBIC)
	_tween.tween_property(self, "position", spot.foot(), SLIDE_SECONDS)
	_tween.tween_property(self, "scale", goal, SLIDE_SECONDS)
	_tween.tween_property(_shade, "modulate:a", 0.0, SLIDE_SECONDS)
	_tween.tween_method(
		func(gone: float) -> void:
			var now := from.lerp(MeetingSpot.SAND, gone)
			_vessel.pour(now.x, now.y),
		0.0,
		1.0,
		SLIDE_SECONDS
	)


func _stop() -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()


func _process(delta: float) -> void:
	_clock = fmod(_clock + delta, CYCLE_SECONDS)
	_pour()


## 上と下の部屋の砂。
func _shares() -> Vector2:
	var gone := clampf(_clock / (CYCLE_SECONDS - TURN_SECONDS), 0.0, 1.0)
	return Vector2(FULL * (1.0 - gone), FULL * gone)


func _pour() -> void:
	var shares := _shares()
	var turned := (_clock - (CYCLE_SECONDS - TURN_SECONDS)) / TURN_SECONDS
	if turned > 0.0:
		_vessel.pour(shares.x, shares.y, PI * smoothstep(0.0, 1.0, turned))
	else:
		_vessel.pour(shares.x, shares.y, 0.0, 1.0 if is_processing() else 0.0)


func _paint_shade(shape: PaintedShape) -> void:
	var shade := Color(SandPalette.today().plate_low, SHADOW_ALPHA)
	UiKit.glow(shape.get_canvas_item(), Vector2.ZERO, SHADOW * _tall, shade)
