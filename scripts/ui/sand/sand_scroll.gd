class_name SandScroll
extends RefCounted
## 砂の面の上の細いスクロールの棒(GameDesign.md 9章)。溝は地の色を少し沈め、つまみは夜の色。

const WIDTH := 5.0
const TRACK_ALPHA := 0.25
const GRIP_ALPHA := 0.7


## `on_dark` は暗い面の上に置くとき。
static func dress(scroll: ScrollContainer, scale := 1.0, on_dark := false) -> void:
	var palette := SandPalette.today()
	var color := palette.soft if on_dark else palette.plate_low
	var bar := scroll.get_v_scroll_bar()
	var grip := _bar(Color(color, GRIP_ALPHA), scale)
	bar.add_theme_stylebox_override("scroll", _bar(Color(color, TRACK_ALPHA), scale))
	bar.add_theme_stylebox_override("scroll_focus", _bar(Color(color, TRACK_ALPHA), scale))
	bar.add_theme_stylebox_override("grabber", grip)
	bar.add_theme_stylebox_override("grabber_highlight", _bar(color, scale))
	bar.add_theme_stylebox_override("grabber_pressed", _bar(color, scale))


static func _bar(color: Color, scale: float) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.set_corner_radius_all(ceili(WIDTH * scale * 0.5))
	style.content_margin_left = WIDTH * scale * 0.5
	style.content_margin_right = WIDTH * scale * 0.5
	return style
