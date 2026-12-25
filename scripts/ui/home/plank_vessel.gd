class_name PlankVessel
extends Control
## 押し込む板の上に立つ器1つ(Architecture.md 4.0.7節)。原点は足元の中央。
## 板の沈みと傾きは親の板から掛かるので、ここでは浮きと、揺れの差だけを足す。

const SHADOW := Vector2(0.36, 0.036)
const SHADOW_ALPHA := 0.7

var rider: PlankRider
## 上の部屋に残っている砂の割合。
var share := 0.5
var _height := 0.0
var _vessel := HourglassVessel.new()
var _grains := SandGrains.new()
var _swing := GlassSwing.new()


func _init(p_rider: PlankRider, p_share: float) -> void:
	rider = p_rider
	share = p_share
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_vessel)
	add_child(_grains)
	rider.shook.connect(_jolt)
	rider.landed.connect(func() -> void: GlassSwing.kick(_grains, Vector2.ZERO, _height))


## `_init` で切っても、準備ができたときにエンジンが有効へ戻す。
func _ready() -> void:
	set_process(false)


func stand(key: String, height: float) -> void:
	_height = height
	_vessel.show_form(key, height, height * ScreenOrientation.pixel_scale())
	_pour()
	queue_redraw()


## 板が動いた。`tilt` は板の傾き。
func ride(tilt: float) -> void:
	_vessel.position.y = -rider.air
	_vessel.rotation = rider.lean - tilt


func _jolt(speed: float) -> void:
	_swing.speed += speed
	set_process(true)


func _process(delta: float) -> void:
	_swing.advance(delta)
	if _swing.is_still():
		_swing.settle()
		set_process(false)
	_pour()


func _pour() -> void:
	_vessel.pour(share, 1.0 - share, _swing.lean(), _swing.flow())


func _draw() -> void:
	var dark := Color(0.0, 0.0, 0.0, SHADOW_ALPHA)
	UiKit.glow(get_canvas_item(), Vector2.ZERO, SHADOW * _height, dark)
