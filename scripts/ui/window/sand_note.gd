class_name SandNote
extends Control
## 板の上の文(Architecture.md 10.26節)。幅に合わせて文節で折り、背丈は行の数で決まる。

const LEADING := 1.55
const FIRST := 1.08

var text := "":
	set(value):
		if text != value:
			text = value
			_wrap()
var color := Color.WHITE:
	set(value):
		color = value
		queue_redraw()
var align := HORIZONTAL_ALIGNMENT_LEFT
## 見出しの明朝で書く。
var heading := false
## 0より大きければ、この高さの1行の箱の中央に書く(右に並ぶ物と高さをそろえるため)。
var line_box := 0.0:
	set(value):
		line_box = value
		custom_minimum_size.y = value
		queue_redraw()
var _px := UiPalette.T_BODY
var _room := 0.0
var _rows := PackedStringArray()


func _init(words: String, px: int, ink: Color, room: float) -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_px = px
	_room = room
	color = ink
	text = words
	_wrap()


func rows() -> int:
	return _rows.size()


func _wrap() -> void:
	_rows.clear()
	for part in text.split("\n"):
		_rows.append_array(SandText.paragraph(part, _px, _room))
	custom_minimum_size = Vector2(_room, 0.0)
	if not _rows.is_empty():
		custom_minimum_size.y = _px * (FIRST + LEADING * (_rows.size() - 1) + LEADING - FIRST)
	queue_redraw()


func _draw() -> void:
	var at := Vector2(0.0, _px * FIRST)
	if line_box > 0.0:
		at.y = line_box * 0.5 + _px * SandWindow.BASELINE
	if align == HORIZONTAL_ALIGNMENT_CENTER:
		at.x = size.x * 0.5
	elif align == HORIZONTAL_ALIGNMENT_RIGHT:
		at.x = size.x
	for row in _rows:
		if heading:
			SandText.title(self, row, at, _px, color, 1.0, align)
		else:
			SandText.line(self, row, at, _px, color, align)
		at.y += _px * LEADING
