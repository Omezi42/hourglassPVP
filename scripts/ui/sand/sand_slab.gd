class_name SandSlab
extends Button
## 板(Architecture.md 10.24節)。砂の上に置いた黒い板のボタン。
##
## `Button` を継承するのは `disabled`・`pressed`・押下音(`SoundBank.wire_tree()`)をそのまま使うため。
## **`text` は空のままにし、文言は `label` として自前で描く**(字の大きさと色を面の役割から決めるため)。

enum Kind {
	## その画面でいちばん大事な1手。明朝の大きな字。
	MAIN,
	## 主の板と並ぶ、同じ造りの小さな板。
	SIDE,
	## 砂の上へ置いた小さな板。
	SMALL,
	## 砂色の小さな板(いま押してほしい操作)。
	BRIGHT,
}

const STATES: Array[String] = ["normal", "hover", "pressed", "disabled", "focus", "hover_pressed"]
const CORNER := 3.0
const SHADOW_SHIFT := Vector2(2.0, 4.0)
const SHADOW_ALPHA := 0.35
## 乗るとせり上がり、押すと沈む量。
const HOVER_RISE := 2.0
const PRESS_SINK := 3.0
const DISABLED_TEXT_ALPHA := 0.4
const DISABLED_FACE_ALPHA := 0.55
const BASELINE := 0.36
const SIDE_PADDING := 10.0
## 主の板の、手前を向いた上の面の厚み。
const LIP := 9.0
const LIP_INSET := 1.3
const EDGE := 1.5
const EDGE_ALPHA := 0.75
const MIN_FONT := 12
## 主の板の字。左へ寄せ、添える1行はその右(`note_below` なら下)へ置く。
const MAIN_LIP := 12.0
const MAIN_INDENT := 26.0
const MAIN_TRACKING := 3.0
const NOTE_GAP := 30.0
const NOTE_LIFT := 0.10
const NOTE_DROP := 0.74

var kind := Kind.SMALL
var label := "":
	set(value):
		if label != value:
			label = value
			queue_redraw()
## 語の後ろへ添える小さな数字(残り秒)。空なら出さない。
var badge := "":
	set(value):
		if badge != value:
			badge = value
			queue_redraw()
## 主の板へ添える1行。
var note := ""
var note_font := UiPalette.T_BODY
var note_below := false
## 字を置く高さ(板の下端が砂に埋まるとき)。0なら板の高さいっぱい。
var text_height := 0.0
## 取り返せない操作(投了)。赤い字にする。
var danger := false
var font_size := UiPalette.T_BODY
## 面の外まで押せる幅。指で押しやすい大きさを、面を大きくせずに確保する。
var reach := Vector2.ZERO

var _hover := 0.0
var _press := 0.0
var _hover_tween: Tween
var _press_tween: Tween


static func make(text: String, face: Vector2, px: int, role := Kind.SMALL) -> SandSlab:
	var slab := SandSlab.new()
	slab.label = text
	slab.kind = role
	slab.font_size = px
	slab.custom_minimum_size = face
	slab.size = face
	return slab


## どの状態でも何も描かない面にする。自前で描くボタン(手番の板の各部)も使う。
static func strip_styles(button: Button) -> void:
	button.focus_mode = Control.FOCUS_NONE
	button.flat = true
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var empty := StyleBoxEmpty.new()
	for state in STATES:
		button.add_theme_stylebox_override(state, empty)


func _init() -> void:
	strip_styles(self)
	mouse_entered.connect(_aim_hover.bind(1.0))
	mouse_exited.connect(_aim_hover.bind(0.0))
	button_down.connect(_aim_press.bind(1.0))
	button_up.connect(_aim_press.bind(0.0))
	visibility_changed.connect(_settle)


func _has_point(point: Vector2) -> bool:
	return Rect2(-reach, size + reach * 2.0).has_point(point)


func _aim_hover(target: float) -> void:
	if _hover_tween != null and _hover_tween.is_valid():
		_hover_tween.kill()
	if not is_inside_tree() or (disabled and target > 0.0):
		return
	_hover_tween = create_tween()
	_hover_tween.set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	_hover_tween.tween_method(_set_hover, _hover, target, UiPalette.DUR_HOVER)


func _aim_press(target: float) -> void:
	if _press_tween != null and _press_tween.is_valid():
		_press_tween.kill()
	if not is_inside_tree() or (disabled and target > 0.0):
		return
	_press_tween = create_tween()
	_press_tween.set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	_press_tween.tween_method(_set_press, _press, target, UiPalette.DUR_PRESS)


## 隠れた間に `mouse_exited` が届かないことがあるため、出し消しのたびに平らへ戻す。
func _settle() -> void:
	if not is_visible_in_tree():
		_hover = 0.0
		_press = 0.0


func _set_hover(value: float) -> void:
	_hover = value
	queue_redraw()


func _set_press(value: float) -> void:
	_press = value
	queue_redraw()


func _draw() -> void:
	var palette := SandPalette.today()
	var hover := 0.0 if disabled else _hover
	var press := 0.0 if disabled else _press
	var shift := Vector2(0.0, press * PRESS_SINK - hover * (1.0 - press) * HOVER_RISE)
	var face := Rect2(shift, size)
	if kind == Kind.MAIN or kind == Kind.SIDE:
		var lip := MAIN_LIP if kind == Kind.MAIN else LIP
		draw_plank(get_canvas_item(), face, palette, lip, hover)
	else:
		_draw_small(face, palette, hover, 1.0 - press)
	var color := palette.text
	if danger:
		color = SandPalette.danger
	elif kind == Kind.BRIGHT:
		color = palette.ink
	if disabled:
		color.a = DISABLED_TEXT_ALPHA
	if text_height > 0.0:
		face.size.y = text_height
	if kind == Kind.MAIN:
		_draw_main_text(face, color, palette.accent)
	else:
		_draw_label(face, color)


func _draw_small(face: Rect2, palette: SandPalette, hover: float, lift: float) -> void:
	var ci := get_canvas_item()
	if not disabled:
		var cast := Rect2(face.position + SHADOW_SHIFT * (0.4 + 0.6 * lift), face.size)
		UiKit.fill(ci, UiKit.rr(cast, CORNER), Color(palette.plate_low, SHADOW_ALPHA))
	var bright := kind == Kind.BRIGHT
	var top := palette.sand_hi if bright else palette.plate_top
	var low := palette.sand_low if bright else palette.plate_low
	top = top.lightened(0.10 * hover)
	low = low.lightened(0.06 * hover)
	if disabled:
		top.a = DISABLED_FACE_ALPHA
		low.a = DISABLED_FACE_ALPHA
	UiKit.vgrad(ci, UiKit.rr(face, CORNER), [[0.0, top], [1.0, low]], true)


## 板の面。手前を向いた上の面・正面・上の縁の細い照り。
static func draw_plank(ci: RID, face: Rect2, palette: SandPalette, lip: float, lit := 0.0) -> void:
	var inset := lip * LIP_INSET
	var top := PackedVector2Array(
		[
			face.position + Vector2(inset, -lip),
			Vector2(face.end.x - inset, face.position.y - lip),
			Vector2(face.end.x, face.position.y),
			face.position,
		]
	)
	(
		ShapePaint
		. polygon(
			ci,
			top,
			PackedColorArray(
				[
					palette.plate_top.lerp(palette.accent, 0.10),
					palette.plate_top,
					palette.plate_top.lightened(0.05),
					palette.plate_top.lerp(palette.accent, 0.22),
				]
			)
		)
	)
	var high := palette.plate_hi.lightened(0.08 * lit)
	UiKit.vgrad(ci, UiKit.rr(face, 2.0), [[0.0, high], [1.0, palette.plate_low]])
	RenderingServer.canvas_item_add_rect(
		ci, Rect2(face.position, Vector2(face.size.x, EDGE)), Color(palette.accent, EDGE_ALPHA)
	)


func _draw_label(face: Rect2, color: Color) -> void:
	var text := label if badge.is_empty() else "%s %s" % [label, badge]
	if text.is_empty():
		return
	var font := TextGlyphs.ui_font()
	var px := font_size
	var width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	while px > MIN_FONT and width > size.x - SIDE_PADDING:
		px -= 1
		width = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	var at := face.get_center() + Vector2(-width * 0.5, px * BASELINE)
	draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, px, color)


func _draw_main_text(face: Rect2, color: Color, note_color: Color) -> void:
	var plain := TextGlyphs.ui_font()
	var font := UiFonts.display_font_for(label, plain)
	var below := note_below and not note.is_empty()
	var at := face.position + Vector2(MAIN_INDENT, face.size.y * 0.5 + font_size * BASELINE)
	if below:
		at.y -= note_font * NOTE_DROP
	for i in label.length():
		var glyph := label[i]
		draw_string(font, at, glyph, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)
		var step := font.get_string_size(glyph, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
		at.x += step + MAIN_TRACKING
	if note.is_empty():
		return
	if below:
		at = Vector2(face.position.x + MAIN_INDENT, at.y + note_font * (1.0 + NOTE_DROP))
	else:
		at += Vector2(NOTE_GAP, -font_size * NOTE_LIFT)
	if disabled:
		note_color.a = DISABLED_TEXT_ALPHA
	draw_string(plain, at, note, HORIZONTAL_ALIGNMENT_LEFT, -1, note_font, note_color)
