class_name StatsSun
extends Control
## 勝率の日(GameDesign.md 19章「画面」)。勝ちの割合だけ、下から砂で満ちる。原点は日の中心。
## 数字は、砂に浸かった所だけが墨の色になる(`disc_ink.gdshader`)。

const CAPTION := "勝率"
const FILL_SHADER := preload("res://resources/shaders/sand/disc_fill.gdshader")
const INK_SHADER := preload("res://resources/shaders/sand/disc_ink.gdshader")
## 砂の無い所に残す、日の色の割合。
const EMPTY_GLOW := 0.2

var _rate := 0.0
var _shown := 0.0
var _empty := true
var _portrait := false
var _sand := ColorRect.new()
var _paint := ShaderMaterial.new()
var _ink := ShaderMaterial.new()
var _number := PaintedShape.new(_paint_number)


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_paint.shader = FILL_SHADER
	_ink.shader = INK_SHADER
	_sand.material = _paint
	_sand.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_number.material = _ink
	add_child(_sand)
	add_child(_number)


func compose(portrait: bool) -> void:
	_portrait = portrait
	position = SandLand.disc_of(StatsDunes.POSE)
	var radius := SandLand.disc_radius_of(StatsDunes.POSE)
	_sand.position = -Vector2.ONE * radius
	_sand.size = Vector2.ONE * radius * 2.0
	var palette := SandPalette.today()
	_paint.set_shader_parameter("lit", palette.sand_hi)
	_paint.set_shader_parameter("deep", palette.sand_mid)
	_paint.set_shader_parameter("empty", palette.sky_low.lerp(palette.disc_color, EMPTY_GLOW))
	_ink.set_shader_parameter("dry", palette.text)
	_ink.set_shader_parameter("wet", palette.ink)
	_ink.set_shader_parameter("radius", radius)
	_show(_shown)


## `total` の勝率にする。対局が無ければ、砂の無い日だけを出す。
func show_rate(total: StatsRecord.Tally) -> void:
	_empty = total.games == 0
	_rate = total.rate()
	_show(_rate)


## 砂が下から勝率の高さまで溜まる。
func fill(tween: Tween, at: float, seconds: float) -> void:
	_show(0.0)
	tween.tween_method(_show, 0.0, _rate, seconds).set_delay(at).set_ease(Tween.EASE_OUT).set_trans(
		Tween.TRANS_CUBIC
	)


func settle() -> void:
	_show(_rate)


func _show(level: float) -> void:
	_shown = level
	_paint.set_shader_parameter("level", level)
	_ink.set_shader_parameter("level", level)
	_number.repaint()


func _paint_number(shape: PaintedShape) -> void:
	if _empty:
		return
	var center := HORIZONTAL_ALIGNMENT_CENTER
	var px := 74 if _portrait else 70
	var small := 24 if _portrait else 18
	SandText.line(
		shape, StatsRecord.percent_of(_shown), Vector2(0.0, px * 0.4), px, Color.WHITE, center
	)
	SandText.line(shape, CAPTION, Vector2(0.0, px * 0.4 + small * 1.75), small, Color.WHITE, center)
