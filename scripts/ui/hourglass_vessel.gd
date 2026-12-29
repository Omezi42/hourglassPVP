class_name HourglassVessel
extends Control
## 器1つ(GameDesign.md 9章 / Architecture.md 10.19節)。後ろの部品・ガラスと砂・手前の部品の3枚を重ねる。
##
## **原点は足元の中央。**`pour()` で上下の部屋の砂とガラスの傾きを渡す。値が変わったときだけ
## シェーダーへ渡し直すので、止まっている器は何も計算しない。

const GLASS_SHADER := preload("res://resources/shaders/hourglass/glass.gdshader")
const SKIN_SHADER := preload("res://resources/shaders/hourglass/skin.gdshader")
## ガラスを描く矩形の、ガラスの外側の余白(輪郭の線のぶん)と幅。
const GLASS_MARGIN := 8.0
const GLASS_WIDTH := 240.0
## 後ろの部品へ落ちるガラスの影の幅。
const GLASS_SHADOW_WIDTH := 96.0
## ガラスに映る空と、奥の暗がり。
const SKY_TONE := Vector3(0.72, 0.035, 250.0)
const DEEP_TONE := Vector3(0.20, 0.045, 292.0)

var art_key := ""
## 0 = 立っている、1 = 砂に崩れきった。
var crumble := 0.0:
	set(value):
		if crumble != value:
			crumble = value
			_set_skin("crumble", value)
			_glass.visible = value <= 0.0
## 当たった瞬間の白。
var flash := 0.0:
	set(value):
		if flash != value:
			flash = value
			_set_skin("flash", value)
			_glass_material.set_shader_parameter("flash", value)

var _form: HourglassFormData
var _liquid := false
var _back := TextureRect.new()
var _glass := ColorRect.new()
var _front := TextureRect.new()
var _glass_material := ShaderMaterial.new()
var _poured := Vector4(-1.0, -1.0, 0.0, 0.0)


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_glass_material.shader = GLASS_SHADER
	_glass.material = _glass_material
	for part: Control in [_back, _glass, _front]:
		part.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(part)
	for part: TextureRect in [_back, _front]:
		var skin := ShaderMaterial.new()
		skin.shader = SKIN_SHADER
		part.material = skin
		part.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		part.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		part.position = Vector2(-HourglassForms.BOX.x * 0.5, -HourglassForms.FOOT_Y)
		part.size = HourglassForms.BOX


## 高さ `height` の器にする。`pixels` は実際に描かれる高さ(部品を描く細かさを決める)。
func show_form(p_art_key: String, height: float, pixels: float) -> void:
	art_key = p_art_key
	_form = HourglassForms.form(art_key)
	_liquid = HourglassForms.sand_kind(art_key) == HourglassForms.LIQUID
	scale = Vector2.ONE * height / HourglassForms.BOX.y
	var step := HourglassForms.scale_for(pixels)
	var sand := HourglassForms.sand_color(art_key)
	var palette := SandPalette.of(sand)
	_back.texture = HourglassForms.layer(art_key, HourglassForms.BACK, step)
	_front.texture = HourglassForms.layer(art_key, HourglassForms.FRONT, step)
	_set_skin("dust", _rgb(palette.sand_hi))
	_set_skin("crumble_to", _rgb(palette.sand_mid))
	var back_skin: ShaderMaterial = _back.material
	back_skin.set_shader_parameter("over_tex", _front.texture)
	back_skin.set_shader_parameter("over", 1.0)
	var shadow := Vector4(_form.neck.x, _form.neck.y, GLASS_SHADOW_WIDTH, _form.room_height)
	back_skin.set_shader_parameter("glass_at", shadow)
	_place_glass(sand)
	_poured = Vector4(-1.0, -1.0, 0.0, 0.0)


func _place_glass(sand: Color) -> void:
	var half := Vector2(GLASS_WIDTH * 0.5, _form.room_height + GLASS_MARGIN)
	var corner := _form.neck - half
	_glass.position = corner - Vector2(0.0, HourglassForms.FOOT_Y)
	_glass.size = half * 2.0
	_glass.pivot_offset = half
	var values := {
		"box": Vector4(corner.x, corner.y, half.x * 2.0, half.y * 2.0),
		"widths": _form.glass_widths,
		"neck": _form.neck,
		"room": _form.room_height,
		"sand": _rgb(sand),
		"sky": _rgb(SandPalette.lch(SKY_TONE.x, SKY_TONE.y, SKY_TONE.z)),
		"deep": _rgb(SandPalette.lch(DEEP_TONE.x, DEEP_TONE.y, DEEP_TONE.z)),
		"kind": HourglassForms.sand_kind(art_key),
	}
	for key: String in values:
		_glass_material.set_shader_parameter(key, values[key])


## 上の部屋と下の部屋の砂(満杯を1とする割合)、ガラスの傾き(ラジアン)、首を落ちる砂の濃さ。
func pour(upper: float, lower: float, turn := 0.0, flow := 0.0) -> void:
	var next := Vector4(upper, lower, turn, flow)
	if _form == null or next == _poured:
		return
	_poured = next
	_glass.rotation = turn
	_glass_material.set_shader_parameter(
		"upper", HourglassSandLevels.upper(_form, upper, turn, flow)
	)
	_glass_material.set_shader_parameter(
		"lower", HourglassSandLevels.lower(_form, lower, turn, _liquid)
	)
	_glass_material.set_shader_parameter("flow", flow)


## 体力と攻撃力の砂。満杯は、札の総量といまの合計の大きいほう(減ったぶんが、消えた砂に見える)。
func pour_stats(health: float, attack: float, total: int, turn := 0.0, flow := 0.0) -> void:
	var full := maxf(maxf(total, health + attack), 1.0)
	pour(maxf(health, 0.0) / full, maxf(attack, 0.0) / full, turn, flow)


## ガラスの中の空気の色を替える(既定は夜の暗がり)。`show_form()` の後に呼ぶ。
func tint_air(color: Color) -> void:
	_glass_material.set_shader_parameter("deep", _rgb(color))


func _set_skin(key: String, value: Variant) -> void:
	for part: TextureRect in [_back, _front]:
		(part.material as ShaderMaterial).set_shader_parameter(key, value)


static func _rgb(color: Color) -> Vector3:
	return Vector3(color.r, color.g, color.b)
