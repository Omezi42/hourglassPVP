class_name SandField
extends RefCounted
## 字の入力欄の見た目(Architecture.md 10.26節)。囲わずに下線だけを引き、書いているあいだは線が明るくなる。

const LINE_ALPHA := 0.55
const PICK_ALPHA := 0.35
const LINE := 2
const SIDE := 8.0


static func dress(edit: LineEdit, px: int) -> void:
	var palette := SandPalette.today()
	edit.add_theme_font_size_override("font_size", px)
	edit.add_theme_constant_override("outline_size", 0)
	edit.add_theme_color_override("font_color", palette.text)
	edit.add_theme_color_override("caret_color", palette.accent)
	edit.add_theme_color_override("font_placeholder_color", Color(palette.soft, LINE_ALPHA))
	edit.add_theme_color_override("selection_color", Color(palette.accent, PICK_ALPHA))
	for state: String in ["normal", "focus", "read_only"]:
		var line := StyleBoxFlat.new()
		line.bg_color = Color.TRANSPARENT
		line.border_color = Color(palette.accent, 1.0 if state == "focus" else LINE_ALPHA)
		line.border_width_bottom = LINE
		line.content_margin_left = SIDE
		line.content_margin_right = SIDE
		edit.add_theme_stylebox_override(state, line)
