class_name SandGround
extends RefCounted
## 物が立つ砂の面(Architecture.md 10.24節)。足元の砂・くぼみ・字を、その下の地形と同じ色と模様で描くための値の組。

## くぼみの暗さ(奥 → 手前)。
const HOLLOW_ALPHA := Vector2(0.42, 0.08)
const WARM_RIM_ALPHA := 0.35
const COLD_RIM_ALPHA := 0.18

static var _loose: SandGround

## 地形のシェーダーと同じ uniform の値(`SandScene.front_values()`)。
var values: Dictionary
## この砂の上の字と、控えめな字。
var text: Color
var text_soft: Color
## 砂が舞うときの色。
var dust: Array = []
var hollow: Color
var rim: Color
## 手番の明暗。地形の絵に掛けている色と同じ色を、足元の砂にも掛ける。
var tint := Color.WHITE


static func of(
	front: SandFront, palette: SandPalette, screen_bottom: float, pattern_scale: float
) -> SandGround:
	var ground := SandGround.new()
	ground.values = SandScene.front_values(front, palette, screen_bottom, pattern_scale)
	var colors := front.colors(palette)
	var cold := front.tone == SandFront.Tone.COLD
	ground.text = palette.text if cold else palette.ink
	ground.text_soft = palette.accent if cold else palette.ink_soft
	ground.dust = [colors[0], colors[1], colors[0].lightened(0.2)]
	ground.hollow = palette.ink
	ground.rim = Color(palette.sand_hi, COLD_RIM_ALPHA if cold else WARM_RIM_ALPHA)
	return ground


## 地形の無い所に置いた駒(教材の盤面など)の砂。
static func loose() -> SandGround:
	if _loose == null:
		var front := SandFront.new()
		front.tone = SandFront.Tone.WARM
		_loose = of(front, SandPalette.today(), front.bottom, 1.0)
	return _loose
