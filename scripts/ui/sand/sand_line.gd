class_name SandLine
extends Control
## 1行の字(Architecture.md 10.24節)。大きさと色の違う字を、同じ足元の線へ並べて直に置く。
## `position` は足元の線の上の点で、`align` に従って左・中央・右へ伸びる。

const MIN_FONT_RATIO := 0.4

var align := HORIZONTAL_ALIGNMENT_LEFT
## 収める幅。超えるときは、並びごと字を縮める。
var room := INF
var _pieces: Array[Piece] = []


class Piece:
	extends RefCounted
	var text := ""
	var px := 16
	var color := Color.WHITE
	## 決まった見出しの明朝(`UiFonts.display_font_for()`)。
	var display := false
	var tracking := 0.0
	## 前の字とのあき(字の大きさは縮めても、比は保つ)。
	var gap := 0.0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


static func piece(text: String, px: int, color: Color, gap := 0.0) -> Piece:
	var made := Piece.new()
	made.text = text
	made.px = px
	made.color = color
	made.gap = gap
	return made


## 見出しの字。
static func title(text: String, px: int, color: Color, tracking := 0.0) -> Piece:
	var made := piece(text, px, color)
	made.display = true
	made.tracking = tracking
	return made


func write(pieces: Array[Piece]) -> void:
	_pieces = pieces
	queue_redraw()


func is_blank() -> bool:
	return _pieces.is_empty()


## 縮める前の幅。
func width() -> float:
	var total := 0.0
	for one in _pieces:
		total += one.gap + _piece_width(one, one.px)
	return total


func _piece_width(one: Piece, px: int) -> float:
	var tracked := one.tracking * maxi(one.text.length() - 1, 0) * px / one.px
	return (
		_font(one).get_string_size(one.text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x + tracked
	)


func _font(one: Piece) -> Font:
	var plain := TextGlyphs.ui_font()
	return UiFonts.display_font_for(one.text, plain) if one.display else plain


func _draw() -> void:
	var natural := width()
	var fit := clampf(room / maxf(natural, 1.0), MIN_FONT_RATIO, 1.0)
	var at := Vector2.ZERO
	if align == HORIZONTAL_ALIGNMENT_CENTER:
		at.x = -natural * fit * 0.5
	elif align == HORIZONTAL_ALIGNMENT_RIGHT:
		at.x = -natural * fit
	for one in _pieces:
		at.x += one.gap * fit
		var px := maxi(floori(one.px * fit), 1)
		_draw_piece(one, px, at)
		at.x += _piece_width(one, px)


func _draw_piece(one: Piece, px: int, at: Vector2) -> void:
	var font := _font(one)
	if is_zero_approx(one.tracking):
		draw_string(font, at, one.text, HORIZONTAL_ALIGNMENT_LEFT, -1, px, one.color)
		return
	for i in one.text.length():
		var glyph := one.text[i]
		draw_string(font, at, glyph, HORIZONTAL_ALIGNMENT_LEFT, -1, px, one.color)
		at.x += font.get_string_size(glyph, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
		at.x += one.tracking * px / one.px
