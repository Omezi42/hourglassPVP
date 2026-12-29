class_name LinkMark
extends SandTap
## 公式の窓口の印(Discord・X・YouTube)。印の下に名前を添える。

const ICON := 17.0
const ICON_Y := 21.0
const NAME_PX := 14
const NAME_Y := 58.0
const REST_ALPHA := 0.86
const RISE := 2.0
const SINK := 2.0

var _emblem: UiPaint.Emblem
var _name := ""
var _unit := 1.0


func _init(emblem: UiPaint.Emblem, words: String, broad: float, unit: float) -> void:
	super()
	_emblem = emblem
	_name = words
	_unit = unit
	custom_minimum_size = Vector2(broad, 66.0 * unit)


func _draw() -> void:
	var palette := SandPalette.today()
	var ink := Color(palette.text, lerpf(REST_ALPHA, 1.0, _hover))
	var lift := _press * SINK - _hover * (1.0 - _press) * RISE
	var middle := Vector2(size.x * 0.5, ICON_Y * _unit + lift)
	UiPaint.draw_emblem(get_canvas_item(), _emblem, middle, ICON * _unit, ink)
	var foot := Vector2(middle.x, NAME_Y * _unit)
	var px := roundi(NAME_PX * _unit)
	SandText.line(self, _name, foot, px, palette.soft, HORIZONTAL_ALIGNMENT_CENTER)
