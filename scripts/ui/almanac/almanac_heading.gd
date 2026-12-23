class_name AlmanacHeading
extends Control
## テーマ順の見出し(GameDesign.md 9章「砂時計図鑑」)。左にテーマ名、右に「所持 n / m」、下に細い罫。

const BASE := 0.62
const LINE_AT := 0.80
const LINE := 1.5
const LINE_ALPHA := 0.45
const NOTE_SCALE := 0.86
const INSET := 12.0

var _name := ""
var _note := ""
var _px := 18


func _init(theme_name: String, note: String) -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_name = theme_name
	_note = note


func fit(p_size: Vector2, px: int) -> void:
	size = p_size
	_px = px
	queue_redraw()


func _draw() -> void:
	var palette := SandPalette.today()
	var y := size.y * BASE
	var note_px := roundi(_px * NOTE_SCALE)
	var right := HORIZONTAL_ALIGNMENT_RIGHT
	SandText.line(self, _name, Vector2(INSET, y), _px, palette.ink)
	SandText.line(self, _note, Vector2(size.x - INSET, y), note_px, palette.ink_soft, right)
	var rule := Rect2(INSET, size.y * LINE_AT, size.x - INSET * 2.0, LINE)
	draw_rect(rule, Color(palette.ink_soft, LINE_ALPHA))
