class_name MatchManaMark
extends Control
## 情報帯のマナ(GameDesign.md 9章)。いまの数字と、最大マナぶんの菱形の粒。
##
## 粒は左から満ち、払ったぶんは出した札のほうへ砂になって流れる。

## 粒が1つ満ちた(`value` 粒目)。
signal pip_lit(value: int)

## 粒の大きさ(数字の大きさに対する比)と間隔。
const PIP := 0.26
const PIP_STEP := 2.5
const PIP_TALL := Vector2(1.05, 1.3)
const PIP_RIM := 2.2
const PIP_RAISE := 0.34
const EMPTY_ALPHA := 0.25
const NUMBER_GAP := 12.0
const SHIFT_FONT := 0.5
const SHIFT_RAISE := 0.86
const FILL_STEP := 0.09
const FILL_GRAINS := 5
const SPEND_SECONDS := 0.34
const SPEND_GRAINS := 9
const GLOW_SPEED := 6.0
const GLOW_WIDTH := 2.0
const SHORT_BLINK := 0.16
const SHORT_BLINKS := 2

var color := Color.WHITE
var grains: SandGrains

var _plan: MatchBandPlan
var _mana := 0
var _max_mana := 0
## 次の手番の増減の見込み。0なら字を出さない。
var _shift := 0
var _started := false
var _highlight := 0
var _time := 0.0
var _fill: Tween
var _short: Tween
var _marks: Array[PaintedShape] = []


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_process(false)


func place(plan: MatchBandPlan, origin: Vector2) -> void:
	_plan = plan
	position = plan.mana_at - origin
	for mark in _marks:
		mark.repaint()
	queue_redraw()


## `mana` へ増えるときは粒が1つずつ満ちる。減るときは `spend_toward()` が砂を流し、粒はその場で空く。
func show_mana(mana: int, max_mana: int, shift: int) -> void:
	if _started and mana == _mana and max_mana == _max_mana and shift == _shift and not _filling():
		return
	_max_mana = max_mana
	_shift = shift
	if _fill != null and _fill.is_valid():
		_fill.kill()
	if not _started or mana <= _mana:
		_started = true
		_set_mana(mana)
		return
	_fill = create_tween()
	for value in range(_mana + 1, mana + 1):
		_fill.tween_callback(_light_pip.bind(value))
		_fill.tween_interval(FILL_STEP)
	queue_redraw()


func reset() -> void:
	for tween in [_fill, _short]:
		if tween != null and tween.is_valid():
			tween.kill()
	_mana = 0
	_max_mana = 0
	_shift = 0
	_started = false
	highlight(0)
	queue_redraw()


## 左から `count` 個の粒を脈打たせる(カーソルを乗せた札のコスト)。払えないなら光らせない。
func highlight(count: int) -> void:
	if _highlight == count:
		return
	_highlight = count
	_sync_marks()


## 足りないぶんの空いた粒を赤く点滅させる。
func flash_short(cost: int) -> void:
	var first := _mana
	var last := mini(cost, _max_mana)
	if last <= first:
		return
	if _short != null and _short.is_valid():
		_short.kill()
	_ready_marks(last)
	set_process(false)
	for i in _marks.size():
		_marks[i].visible = i >= first and i < last
		_marks[i].self_modulate = SandPalette.danger
		_marks[i].modulate.a = 0.0
	_short = create_tween()
	for blink in SHORT_BLINKS:
		_short.tween_method(_set_marks_alpha, 0.0, 1.0, SHORT_BLINK)
		_short.tween_method(_set_marks_alpha, 1.0, 0.0, SHORT_BLINK)
	_short.tween_callback(_sync_marks)


## 払った `count` 個の粒を、出した札のほうへ砂にして流す。
func spend_toward(count: int, target_global: Vector2) -> void:
	if grains == null:
		return
	var here := get_global_transform()
	for i in mini(count, _mana):
		var how := SandGrains.spray(
			SPEND_GRAINS, _colors(), Vector2.ONE * _pip_radius(), Vector2.ZERO
		)
		how.life = SPEND_SECONDS
		how.size = 3.2
		grains.stream(
			here * _pip_at(_mana - 1 - i), target_global, Vector2(22.0, 30.0), 26.0, 0.08, how
		)


## 数字の中心(画面の上)。
func number_global() -> Vector2:
	return (
		get_global_transform() * Vector2(_number_right() - _font_size() * 0.3, -_font_size() * 0.36)
	)


## 数字と粒の列を合わせた矩形(自分の中の位置)。
func rect() -> Rect2:
	var px := float(_font_size())
	var left := _number_right() - px * 1.3
	return Rect2(left, -px * 0.86, -left, px)


func _process(delta: float) -> void:
	_time += delta
	_set_marks_alpha(0.5 + 0.5 * (sin(_time * GLOW_SPEED) + 1.0) * 0.5)


func _filling() -> bool:
	return _fill != null and _fill.is_running()


func _set_mana(value: int) -> void:
	_mana = value
	_sync_marks()
	queue_redraw()


func _light_pip(value: int) -> void:
	_set_mana(value)
	pip_lit.emit(value)
	if grains == null or not is_visible_in_tree():
		return
	var spray := SandGrains.spray(FILL_GRAINS, _colors(), Vector2(3.0, 3.0), Vector2(0.0, -80.0))
	spray.spread = Vector2(110.0, 60.0)
	spray.life = 0.35
	spray.gravity = 420.0
	spray.size = 2.6
	grains.burst(get_global_transform() * _pip_at(value - 1), spray)


func _colors() -> Array:
	return [SandPalette.mana.lightened(0.35), SandPalette.mana]


func _font_size() -> int:
	return _plan.mana_font if _plan != null else 1


## 粒の数が増えて列が幅を超えるときは、粒と間隔をそろえて縮める。
func _pip_radius() -> float:
	var radius := _font_size() * PIP
	if _plan == null or _max_mana <= 1:
		return radius
	return minf(radius, _plan.mana_room / (_max_mana * PIP_STEP))


func _pip_at(index: int) -> Vector2:
	var radius := _pip_radius()
	var from_right := float(_max_mana - 1 - index)
	return Vector2(-radius - from_right * radius * PIP_STEP, -_font_size() * PIP_RAISE)


func _number_right() -> float:
	return -float(_max_mana) * _pip_radius() * PIP_STEP - NUMBER_GAP


func _sync_marks() -> void:
	if _short != null and _short.is_running():
		return
	var count := _highlight if _highlight <= _mana else 0
	_ready_marks(count)
	for i in _marks.size():
		_marks[i].visible = i < count
		_marks[i].self_modulate = Color.WHITE
	set_process(count > 0)


func _ready_marks(count: int) -> void:
	while _marks.size() < count:
		var mark := PaintedShape.new(_paint_mark)
		add_child(mark)
		_marks.append(mark)
	for i in _marks.size():
		if _marks[i].position != _pip_at(i):
			_marks[i].position = _pip_at(i)
			_marks[i].repaint()


func _set_marks_alpha(alpha: float) -> void:
	for mark in _marks:
		mark.modulate.a = alpha


func _paint_mark(shape: PaintedShape) -> void:
	var points := _diamond(Vector2.ZERO, _pip_radius() + PIP_RIM)
	UiKit.stroke(shape.get_canvas_item(), points, Color.WHITE, GLOW_WIDTH)


static func _diamond(at: Vector2, radius: float) -> PackedVector2Array:
	var half := PIP_TALL * radius
	return PackedVector2Array(
		[
			at - Vector2(0.0, half.y),
			at + Vector2(half.x, 0.0),
			at + Vector2(0.0, half.y),
			at - Vector2(half.x, 0.0),
		]
	)


func _draw() -> void:
	if _plan == null:
		return
	var palette := SandPalette.today()
	var ci := get_canvas_item()
	var radius := _pip_radius()
	for i in _max_mana:
		var at := _pip_at(i)
		UiKit.fill(ci, _diamond(at, radius + PIP_RIM), palette.plate_low)
		var full := i < _mana
		if full:
			UiKit.vgrad(
				ci,
				_diamond(at, radius),
				[[0.0, SandPalette.mana.lightened(0.30)], [1.0, SandPalette.mana]]
			)
		else:
			UiKit.fill(ci, _diamond(at, radius), Color(palette.soft, EMPTY_ALPHA))
	var font := TextGlyphs.ui_font()
	var text := str(_mana)
	var px := _plan.mana_font
	var width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	var at_left := Vector2(_number_right() - width, 0.0)
	draw_string(font, at_left, text, HORIZONTAL_ALIGNMENT_LEFT, -1, px, color)
	if _shift != 0:
		_draw_shift(font)


## 次の手番のマナの増減。効く前に読めるよう、粒の右上へ出す。
func _draw_shift(font: Font) -> void:
	var text := "次 −%d" % -_shift if _shift < 0 else "次 +%d" % _shift
	var px := maxi(int(_plan.mana_font * SHIFT_FONT), UiPalette.T_MICRO)
	var width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	var at := Vector2(-width, -_plan.mana_font * SHIFT_RAISE)
	var tint := SandPalette.danger if _shift < 0 else SandPalette.good
	var ink := SandPalette.today().plate_low
	draw_string_outline(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, px, 4, ink)
	draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, px, tint)
