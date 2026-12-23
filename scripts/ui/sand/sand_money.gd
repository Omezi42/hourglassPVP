class_name SandMoney
extends Control
## 空に直に書いた砂金・砂粒の残高(GameDesign.md 9章・15章)。右端をそろえ、数字の左に小さく単位を添える。
## 増えたときだけ脈打って数え上げる。

const COUNT_SECONDS := 0.5
const PULSE_SECONDS := 0.45
const UNIT_GAP := 10.0
const BASELINE := 0.36
const GLOW := Vector2(0.75, 1.5)
const GLOW_ALPHA := 0.5

var unit := CurrencyRules.CURRENCY_NAME
var _px := UiPalette.T_LEAD
var _unit_px := UiPalette.T_SMALL
var _right := Vector2.ZERO
var _amount := 0
## 表示中の値。数え上げの途中は残高と食い違う。
var _shown := 0.0
var _pulse := 0.0
var _tween: Tween


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## `right` は右端の、字の高さの中央。
func place(right: Vector2, px: int, unit_px: int) -> void:
	_right = right
	_px = px
	_unit_px = unit_px
	_fit()


## `animate` が偽なら数え上げも脈も出さない(開いた直後の残高は、増えたわけではない)。
func set_amount(value: int, animate := true) -> void:
	var grew := animate and value > _amount
	_amount = value
	_stop()
	if not grew:
		_show(float(value))
		_beat(0.0)
		return
	_tween = create_tween().set_parallel(true)
	_tween.tween_method(_show, _shown, float(value), COUNT_SECONDS)
	_tween.tween_method(_beat, 1.0, 0.0, PULSE_SECONDS)


## 飛んできた砂粒が届いた合図。数字は変えない(残高は `set_amount()` が決める)。
func bump() -> void:
	_stop()
	_show(float(_amount))
	_tween = create_tween()
	_tween.tween_method(_beat, 1.0, 0.0, PULSE_SECONDS)


func _stop() -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()


func _show(value: float) -> void:
	_shown = value
	_fit()


func _beat(value: float) -> void:
	_pulse = value
	queue_redraw()


func _number() -> String:
	return CurrencyRules.amount_text(roundi(_shown))


func _fit() -> void:
	var width := SandText.width_of(_number(), _px) + UNIT_GAP
	width += SandText.width_of(unit, _unit_px)
	# 隣を置き直す側は `resized` で追うので、位置を先に決める。
	position = _right - Vector2(width, _px * 0.5)
	size = Vector2(width, _px)
	queue_redraw()


func _draw() -> void:
	var palette := SandPalette.today()
	if _pulse > 0.0:
		var glow := Color(palette.accent, GLOW_ALPHA * _pulse)
		UiKit.glow(get_canvas_item(), size * 0.5, size * GLOW, glow)
	var line := size.y * (0.5 + BASELINE)
	var color := palette.text.lerp(palette.accent, _pulse)
	SandText.line(self, unit, Vector2(0.0, line), _unit_px, palette.soft)
	SandText.line(self, _number(), Vector2(size.x, line), _px, color, HORIZONTAL_ALIGNMENT_RIGHT)
