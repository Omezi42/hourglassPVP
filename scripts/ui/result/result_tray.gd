class_name ResultTray
extends RefCounted
## 結果の場面の、手前の砂に並べるもの(GameDesign.md 24章・27章)。受け取った札・アイコンか、ひとまとまりの文。

const GIFT_GAP := 30.0
const GIFT_TEXT_GAP := 10.0
const GIFT_SUB_FONT := 0.68
const ICON_RATIO := 0.78
const ICON_INSET := 0.17
const HEAD_GAP := 1.5
const MIN_FONT := 14


## 解放したカードとアイコン。
static func gifts(layout: ResultLayout, reward: StageReward) -> Control:
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", int(GIFT_GAP))
	row.alignment = layout.gift_align
	row.position = layout.gift_rect.position
	row.size = layout.gift_rect.size
	for card in reward.cards():
		row.add_child(_gift(layout, _card_visual(layout, card), card.display_name, "新しいカード"))
	for icon_id in reward.icons():
		var title := UserProfileLibrary.get_icon_name(icon_id)
		row.add_child(_gift(layout, _icon_visual(layout, icon_id), title, "新しいアイコン"))
	return row


## 見出しと、砂の幅で折り返す文。
static func words(layout: ResultLayout, heading: String, body: String) -> Control:
	var palette := SandPalette.today()
	var box := VBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.position = layout.words_rect.position
	box.size = layout.words_rect.size
	box.add_theme_constant_override("separation", 2)
	box.add_child(_label(heading, layout.tray_head_font, palette.ink_soft))
	var text := Label.new()
	# 折り返しは幅より先に立てる(Pitfalls.md)。
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.custom_minimum_size.x = layout.words_rect.size.x
	text.text = body
	_dress(text, _fitting_font(layout, body), palette.ink)
	box.add_child(text)
	return box


## 砂の高さに収まる、いちばん大きい字。
static func _fitting_font(layout: ResultLayout, body: String) -> int:
	var font := TextGlyphs.ui_font()
	var room := layout.words_rect.size.y - layout.tray_head_font * HEAD_GAP
	var px := layout.tray_font
	while px > MIN_FONT:
		var need := font.get_multiline_string_size(
			body, HORIZONTAL_ALIGNMENT_LEFT, layout.words_rect.size.x, px
		)
		if need.y <= room:
			break
		px -= 1
	return px


static func _gift(layout: ResultLayout, visual: Control, head: String, sub: String) -> Control:
	var palette := SandPalette.today()
	var item := HBoxContainer.new()
	item.mouse_filter = Control.MOUSE_FILTER_IGNORE
	item.add_theme_constant_override("separation", int(GIFT_TEXT_GAP))
	item.add_child(visual)
	var text := VBoxContainer.new()
	text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	text.alignment = BoxContainer.ALIGNMENT_CENTER
	text.add_theme_constant_override("separation", 0)
	text.add_child(_label(head, layout.gift_font, palette.ink))
	text.add_child(_label(sub, roundi(layout.gift_font * GIFT_SUB_FONT), palette.ink_soft))
	item.add_child(text)
	return item


static func _card_visual(layout: ResultLayout, card: CardData) -> Control:
	var height := layout.gift_rect.size.y
	var visual := Control.new()
	visual.mouse_filter = Control.MOUSE_FILTER_IGNORE
	visual.custom_minimum_size = Vector2(
		height * HourglassForms.BOX.x / HourglassForms.BOX.y, height
	)
	var foot := Vector2(visual.custom_minimum_size.x * 0.5, height)
	if HourglassForms.has_vessel(card.art_key()):
		var vessel := HourglassVessel.new()
		vessel.position = foot
		visual.add_child(vessel)
		vessel.show_form(card.art_key(), height, height * ScreenOrientation.pixel_scale())
		vessel.pour(0.5, 0.5)
		return visual
	visual.draw.connect(
		func() -> void:
			SandMarks.seal(visual, foot - Vector2(0.0, height * 0.5), height * 0.36, card)
	)
	return visual


## アイコンは暗い丸の上へ載せる(白い絵が砂の色に溶けないため)。
static func _icon_visual(layout: ResultLayout, icon_id: String) -> Control:
	var side := layout.gift_rect.size.y * ICON_RATIO
	var visual := Control.new()
	visual.mouse_filter = Control.MOUSE_FILTER_IGNORE
	visual.custom_minimum_size = Vector2(side, layout.gift_rect.size.y)
	var icon := UserProfileLibrary.get_icon_texture(icon_id)
	visual.draw.connect(
		func() -> void:
			var middle := visual.size * 0.5
			var plate := SandPalette.today().plate_low
			UiKit.fill(
				visual.get_canvas_item(), UiKit.ellipse(middle, Vector2.ONE * side * 0.5), plate
			)
			if icon != null:
				var box := Rect2(middle - Vector2.ONE * side * 0.5, Vector2.ONE * side)
				visual.draw_texture_rect(icon, box.grow(-side * ICON_INSET), false)
	)
	return visual


static func _label(text: String, px: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	_dress(label, px, color)
	return label


## 砂へ直に書く字。テーマの影は砂の上では汚れに見えるため外す。
static func _dress(label: Label, px: int, color: Color) -> void:
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size", px)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_shadow_color", Color.TRANSPARENT)
	label.add_theme_constant_override("outline_size", 0)
