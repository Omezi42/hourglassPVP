class_name CodeTiles
extends Control
## 数字だけのコード(ルームコード・デッキコード)を、黒い板に掘った穴へ1桁ずつ入れる(GameDesign.md 9章・11章)。
##
## 入力を受けるときは透明な `LineEdit` を全面へ重ねる。字は穴が描くため、`LineEdit` 自身の字・枠・カーソルは見せない。

signal submitted
## 数字を入れた・消した・全部消したなど、コードが変わるたびに出る。
signal code_changed(code: String)

const GAP := 0.1
const CORNER := 0.09
const RIM := 2.0
const EMPTY_RIM := 0.45
const SHADE_AT := 0.16
const DIGIT := 0.68
const CURSOR := Vector2(0.36, 0.045)
const CURSOR_FOOT := 0.14

## 穴の数。組み立てた直後(`make_editable()` より前)に決める。
var digits := RoomMatch.CODE_LENGTH
var code := "":
	set(value):
		if code == value:
			return
		code = value
		queue_redraw()
		code_changed.emit(code)
var input: LineEdit


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## 入力を受けるようにする。呼ぶのは組み立てた直後の1回。
func make_editable(prompt_title: String) -> void:
	input = LineEdit.new()
	input.anchor_right = 1.0
	input.anchor_bottom = 1.0
	input.virtual_keyboard_type = LineEdit.KEYBOARD_TYPE_NUMBER
	input.context_menu_enabled = false
	input.caret_blink = false
	for color_name: String in [
		"font_color",
		"font_uneditable_color",
		"font_selected_color",
		"caret_color",
		"selection_color",
		"font_placeholder_color"
	]:
		input.add_theme_color_override(color_name, Color.TRANSPARENT)
	input.add_theme_constant_override("outline_size", 0)
	for style_name: String in ["normal", "focus", "read_only"]:
		input.add_theme_stylebox_override(style_name, StyleBoxEmpty.new())
	input.text_changed.connect(_on_text_changed)
	input.text_submitted.connect(func(_text: String) -> void: submitted.emit())
	input.focus_entered.connect(queue_redraw)
	input.focus_exited.connect(queue_redraw)
	MobileTextInput.wire(input, prompt_title)
	add_child(input)


func set_editable(editable: bool) -> void:
	if input == null:
		return
	input.editable = editable
	input.mouse_filter = Control.MOUSE_FILTER_STOP if editable else Control.MOUSE_FILTER_IGNORE
	queue_redraw()


func type(text: String) -> void:
	input.text = text
	_on_text_changed(text)


## 数字以外は落とし、穴の数で切る(リンクごと貼られても、先頭の番号だけが残る)。
func _on_text_changed(text: String) -> void:
	var kept := ""
	for ch in text:
		if kept.length() == digits:
			break
		if ch >= "0" and ch <= "9":
			kept += ch
	if kept != text:
		input.text = kept
	input.caret_column = kept.length()
	code = kept


func _draw() -> void:
	var palette := SandPalette.today()
	var broad := size.x / (digits + (digits - 1) * GAP)
	var writing := input != null and input.editable and input.has_focus()
	for i in digits:
		var hole := Rect2(broad * (1.0 + GAP) * i, 0.0, broad, size.y)
		var filled := i < code.length()
		var next := i == code.length() and input != null
		_draw_hole(hole, palette, 1.0 if filled or next else EMPTY_RIM)
		if filled:
			var font_px := roundi(minf(size.y, broad * 1.3) * DIGIT)
			var foot := hole.get_center() + Vector2(0.0, font_px * SandWindow.BASELINE)
			var middle := HORIZONTAL_ALIGNMENT_CENTER
			SandText.line(self, code[i], foot, font_px, palette.accent, middle)
		elif i == code.length() and writing:
			var bar := CURSOR * Vector2(broad, size.y)
			var at := Vector2(hole.get_center().x - bar.x * 0.5, size.y * (1.0 - CURSOR_FOOT))
			draw_rect(Rect2(at, bar), palette.accent)


func _draw_hole(hole: Rect2, palette: SandPalette, bright: float) -> void:
	var ci := get_canvas_item()
	var round_by := hole.size.x * CORNER
	var rim := palette.plate_top.lerp(palette.sand_hi, bright)
	UiKit.fill(ci, UiKit.rr(hole, round_by + RIM), rim)
	var stops := [[0.0, palette.plate_low], [SHADE_AT, palette.plate_hi], [1.0, palette.plate_top]]
	UiKit.vgrad(ci, UiKit.rr(hole.grow(-RIM), round_by), stops)
