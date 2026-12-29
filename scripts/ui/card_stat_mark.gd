class_name CardStatMark
extends Node2D
## 場の駒の足元に出す数字1つ(攻撃力か体力。GameDesign.md 9章)。
##
## 円と数字を別の部品に分けてある。跳ねるのは拡大だけ、反転で反対側へ渡るのは数字だけで、
## どちらも描き直しを伴わない。原点は円の中心。

const PUNCH_SECONDS := 0.25
const PUNCH_GROW := 0.3
const APPEAR_SECONDS := 0.14
const APPEAR_GROW := 1.25
const HIDE_SECONDS := 0.06

var color := Color.WHITE
var radius := 0.0
## 数字を焼く細かさ(`CardView.sharpness()`)。
var sharpness := 0.0

var _value := 0
var _next := 0
var _disc := PaintedShape.new(_paint_disc)
var _digits := PaintedShape.new(_paint_digits)
var _delay: Tween
var _pulse: Tween


func _init(p_color: Color) -> void:
	color = p_color
	add_child(_disc)
	add_child(_digits)


func place(at: Vector2, p_radius: float) -> void:
	position = at
	if radius == p_radius:
		return
	radius = p_radius
	_disc.repaint()
	_digits.repaint()


## 値を替える。`after` 秒待ってから替えると、砂が落ちきるのに合わせられる。
func show_value(value: int, lively: bool, after := 0.0) -> void:
	if value == _next and _next == _value:
		return
	if value == _next and _delay != null and _delay.is_running():
		return
	_next = value
	if _delay != null and _delay.is_valid():
		_delay.kill()
	if not lively:
		_write(value)
		return
	if after <= 0.0:
		_change()
		return
	_delay = create_tween()
	_delay.tween_interval(after)
	_delay.tween_callback(_change)


## 小さくして消す(駒が離れるとき)。
func tuck() -> void:
	_restart()
	_pulse.tween_property(self, "scale", Vector2.ZERO, HIDE_SECONDS)
	_pulse.tween_callback(hide)


## 跳ねて出る(駒が砂から立ちきったとき・戻りきったとき)。
func appear() -> void:
	if visible and scale == Vector2.ONE:
		return
	_restart()
	show()
	scale = Vector2.ONE * 0.01
	_pulse.set_ease(Tween.EASE_OUT)
	_pulse.tween_property(self, "scale", Vector2.ONE * APPEAR_GROW, APPEAR_SECONDS * 0.6)
	_pulse.tween_property(self, "scale", Vector2.ONE, APPEAR_SECONDS * 0.4)


func settle() -> void:
	if _pulse != null and _pulse.is_valid():
		_pulse.kill()
	show()
	scale = Vector2.ONE
	carry(Vector2.ZERO)


## 数字だけを円からずらす(反転で反対側へ渡るとき)。
func carry(offset: Vector2) -> void:
	_digits.position = offset


func _change() -> void:
	_write(_next)
	if not visible:
		return
	_restart()
	_pulse.set_ease(Tween.EASE_OUT)
	_pulse.tween_method(_set_punch, 1.0, 0.0, PUNCH_SECONDS)


func _write(value: int) -> void:
	_value = value
	_digits.repaint()


func _set_punch(amount: float) -> void:
	scale = Vector2.ONE * (1.0 + PUNCH_GROW * amount)


func _restart() -> void:
	if _pulse != null and _pulse.is_valid():
		_pulse.kill()
	_pulse = create_tween()


func _paint_disc(shape: PaintedShape) -> void:
	if radius <= 0.0:
		return
	SandMarks.disc(shape, Vector2.ZERO, radius, color, SandPalette.today().plate_low)


func _paint_digits(shape: PaintedShape) -> void:
	if radius <= 0.0:
		return
	SandMarks.digits(
		shape, TextGlyphs.ui_font(), Vector2.ZERO, radius, _value, Color.WHITE, sharpness
	)
