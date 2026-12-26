class_name SandSlab
extends SandTap
## 板(Architecture.md 10.24節)。砂の上に置いた黒い板のボタン。文言は `label` として自前で描く。

enum Kind {
	## その画面でいちばん大事な1手。明朝の大きな字。
	MAIN,
	## 主の板と並ぶ、同じ造りの小さな板。`note` は字の下の中央へ添える。
	SIDE,
	## 砂の上へ置いた小さな板。
	SMALL,
	## 砂色の小さな板(いま押してほしい操作)。
	BRIGHT,
}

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
const NOTE_LEADING := 1.3
## 小さな板で、字と添える1行のあいだ(字の大きさに対する比)。
const SIDE_NOTE_GAP := 0.45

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
## `note` の後ろへ、見出しと同じ色で添える語(「3位」)。`note` の右に入らなければ次の行へ置く。`note_below` の板だけ。
var note_tail := ""
## 副題を控えめな色にする(いちばん大きい板の脇に並ぶ板)。
var note_quiet := false
## 副題が押せない理由。押せないあいだも読める濃さのまま出す。
var note_is_reason := false
## 字を置く高さ(板の下端が砂に埋まるとき)。0なら板の高さいっぱい。
var text_height := 0.0
## 取り返せない操作(投了)。赤い字にする。
var danger := false
var font_size := UiPalette.T_BODY
## 主の板の字の間。
var tracking := MAIN_TRACKING
## 主の板に添える1行を置く、板の左端からの位置。負なら字のすぐ右。
var note_x := -1.0
## 主の板の右端へ添える字(「3/11」)。空なら出さない。
var tail := ""
var tail_font := UiPalette.T_BODY


static func make(text: String, face: Vector2, px: int, role := Kind.SMALL) -> SandSlab:
	var slab := SandSlab.new()
	slab.label = text
	slab.kind = role
	slab.font_size = px
	slab.custom_minimum_size = face
	slab.size = face
	return slab


## 乗ってせり上がり、押して沈んだ量(下が正)。上に立つ器を一緒に動かすときに読む。
func lift() -> float:
	if disabled:
		return 0.0
	return _press * PRESS_SINK - _hover * (1.0 - _press) * HOVER_RISE


func _draw() -> void:
	var palette := SandPalette.today()
	var hover := 0.0 if disabled else _hover
	var press := 0.0 if disabled else _press
	var face := Rect2(Vector2(0.0, lift()), size)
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
		_draw_main_text(face, color, palette.soft if note_quiet else palette.accent)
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
	if not note.is_empty():
		at.y -= note_font * (1.0 + SIDE_NOTE_GAP) * 0.5
		var soft := SandPalette.today().soft
		if disabled and not note_is_reason:
			soft.a = DISABLED_TEXT_ALPHA
		var foot := Vector2(face.get_center().x, at.y + note_font * (1.0 + SIDE_NOTE_GAP))
		var room := size.x - SIDE_PADDING
		SandText.line(self, note, foot, note_font, soft, HORIZONTAL_ALIGNMENT_CENTER, room)
	draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, px, color)


func _draw_main_text(face: Rect2, color: Color, note_color: Color) -> void:
	var below := note_below and not note.is_empty()
	var at := face.position + Vector2(MAIN_INDENT, face.size.y * 0.5 + font_size * BASELINE)
	var rows := PackedStringArray([note])
	var tail_x := 0.0
	if below:
		var wide := face.size.x - MAIN_INDENT * 2.0
		rows = SandText.lines(note, note_font, wide)
		var count := rows.size()
		if not note_tail.is_empty():
			tail_x = SandText.tail_x(rows[-1], note_tail, note_font, wide)
			count += int(tail_x < 0.0)
		at.y -= note_font * (NOTE_DROP + (count - 1) * NOTE_LEADING * 0.5)
	var width := SandText.title(self, label, at, font_size, color, tracking)
	if not tail.is_empty():
		var middle := face.position.y + face.size.y * 0.5 + tail_font * BASELINE
		var end := Vector2(face.end.x - MAIN_INDENT, middle)
		var soft := SandPalette.today().soft
		SandText.line(self, tail, end, tail_font, soft, HORIZONTAL_ALIGNMENT_RIGHT)
	if note.is_empty():
		return
	if below:
		at = Vector2(face.position.x + MAIN_INDENT, at.y + note_font * (1.0 + NOTE_DROP))
	elif note_x >= 0.0:
		at = Vector2(face.position.x + note_x, at.y - font_size * NOTE_LIFT)
	else:
		at += Vector2(width + tracking + NOTE_GAP, -font_size * NOTE_LIFT)
	if disabled and not note_is_reason:
		note_color.a = DISABLED_TEXT_ALPHA
	for row in rows:
		var room := face.end.x - at.x - SIDE_PADDING
		SandText.line(self, row, at, note_font, note_color, HORIZONTAL_ALIGNMENT_LEFT, room)
		at.y += note_font * NOTE_LEADING
	if below and not note_tail.is_empty():
		if tail_x >= 0.0:
			at += Vector2(tail_x, -note_font * NOTE_LEADING)
		SandText.line(self, note_tail, at, note_font, color)
