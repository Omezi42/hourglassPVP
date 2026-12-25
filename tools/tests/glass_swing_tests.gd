extends RefCounted
## 指に付いて回るガラス(`GlassSwing`)の、返る・戻る・押した扱いの分かれ目を確かめる。

const TALL := 300.0
const ARM := 90.0
const FRAME := 1.0 / 60.0
const PULL_FRAMES := 30
## 振り子が止まるまでの上限。
const REST_FRAMES := 600

var _tipped := 0


func run(assert_true: Callable) -> void:
	var back := _turned_by(60.0)
	assert_true.call(not back.is_upturned(), "GlassSwing: short of level goes back")
	assert_true.call(_tipped == 0, "GlassSwing: going back makes no turning sound")
	for degrees: float in [120.0, -120.0]:
		var over := _turned_by(degrees)
		assert_true.call(over.is_upturned(), "GlassSwing: past level turns over %d" % degrees)
		assert_true.call(_tipped == 1, "GlassSwing: one sound per grab %d" % degrees)
		assert_true.call(over.settle() and over.angle == 0.0, "GlassSwing: settles upright")
	var twice := _turned_by(330.0)
	assert_true.call(not twice.is_upturned(), "GlassSwing: a full round is not turned over")
	_test_tap(assert_true)


## 押しただけの指は引いた扱いにせず、回っている途中を止めた指は押した扱いにしない。
func _test_tap(assert_true: Callable) -> void:
	var swing := GlassSwing.new()
	swing.tall = TALL
	swing.feel(_button(Vector2(0.0, -ARM), true), Vector2.ZERO)
	var began := swing.feel(_motion(Vector2(2.0, -ARM)), Vector2.ZERO)
	assert_true.call(not began and not swing.dragged, "GlassSwing: a wobble is still a tap")
	swing.feel(_button(Vector2(2.0, -ARM), false), Vector2.ZERO)
	swing.speed = GlassSwing.CATCH * 4.0
	swing.feel(_button(Vector2(0.0, -ARM), true), Vector2.ZERO)
	assert_true.call(swing.dragged, "GlassSwing: catching a moving glass is not a tap")


## 首の真上をつかんで `degrees` だけ回し、止めて離して、立ち直るまで待つ。
func _turned_by(degrees: float) -> GlassSwing:
	var swing := GlassSwing.new()
	swing.tall = TALL
	_tipped = 0
	swing.tipped.connect(func() -> void: _tipped += 1)
	var up := Vector2(0.0, -ARM)
	swing.feel(_button(up, true), Vector2.ZERO)
	for i in range(1, PULL_FRAMES * 2 + 1):
		var gone := minf(i / float(PULL_FRAMES), 1.0)
		swing.feel(_motion(up.rotated(deg_to_rad(degrees * gone))), Vector2.ZERO)
		swing.advance(FRAME)
	swing.feel(_button(up.rotated(deg_to_rad(degrees)), false), Vector2.ZERO)
	for i in REST_FRAMES:
		swing.advance(FRAME)
		if swing.is_still():
			break
	return swing


static func _button(at: Vector2, pressed: bool) -> InputEventMouseButton:
	var button := InputEventMouseButton.new()
	button.button_index = MOUSE_BUTTON_LEFT
	button.pressed = pressed
	button.position = at
	return button


static func _motion(at: Vector2) -> InputEventMouseMotion:
	var motion := InputEventMouseMotion.new()
	motion.position = at
	return motion
