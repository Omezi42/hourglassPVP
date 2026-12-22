class_name HomeSolo
extends SandTap
## 空に書いた「ソロモード」(GameDesign.md 9章)。遠征の道の星図と、遠征・リーサルパズルの状態。全体が1つのボタン。

const TITLE := "ソロモード"
const EXPEDITION := "遠征"
const PUZZLE := "リーサルパズル"
const BASELINE := 0.36
const TITLE_SHIFT := 0.10
const TITLE_TRACKING := 1.0
const CHEVRON_GAP := 16.0
const CHEVRON := 0.24
const CHEVRON_SLIDE := 5.0
const PRESS_SINK := 2.0
const PORTRAIT_STARS := 1.15
## 状態の行を、見出しの中心からの高さで置く。
const STATUS_TOP := 176.0
const LINE_DROP := 27.0
const NOTE_DROP := 50.0
const NOTE_STEP := 18.0
const COLUMN_GAP := 12.0
const PORTRAIT_STATUS_TOP := 142.0
const PORTRAIT_PUZZLE_DROP := 44.0
const PORTRAIT_NOTE_DROP := 74.0
const PORTRAIT_NOTE_GAP := 16.0

var _status: SoloStatus
var _layout: HomeLayout


func arrange(layout: HomeLayout) -> void:
	_layout = layout
	var rise := layout.head_font * 0.8
	position = layout.solo.position - Vector2(0.0, rise)
	size = layout.solo.size + Vector2(0.0, rise)
	queue_redraw()


func show_status(status: SoloStatus) -> void:
	_status = status
	queue_redraw()


## 「つぎはここ」の札を置く所(見出しのすぐ右の、字の高さの中央)。
func mark_at() -> Vector2:
	var head := _layout.head_font
	var width := SandText.title_width(TITLE, head, TITLE_TRACKING)
	return Vector2(width + CHEVRON_GAP * 2.0 + head * CHEVRON, head * 0.8)


func _draw() -> void:
	if _layout == null or _status == null:
		return
	var palette := SandPalette.today()
	var head := _layout.head_font
	var top := head * 0.8 + _press * PRESS_SINK
	var at := Vector2(-head * TITLE_SHIFT, top + head * BASELINE)
	var end := at.x + SandText.title(self, TITLE, at, head, palette.text, TITLE_TRACKING)
	var tip := Vector2(end + CHEVRON_GAP + _hover * CHEVRON_SLIDE, top)
	SandText.chevron(self, tip, head * CHEVRON, palette.soft.lerp(palette.text, _hover))
	var stars := _layout.star_area
	stars.position.y += top
	RouteStars.draw(self, stars, _status.run, PORTRAIT_STARS if _layout.portrait else 1.0, palette)
	if _layout.portrait:
		_draw_stacked(top + PORTRAIT_STATUS_TOP, palette)
	else:
		_draw_columns(top + STATUS_TOP, palette)


## 横: 遠征とリーサルパズルを左右に並べる。
func _draw_columns(y: float, palette: SandPalette) -> void:
	var half := size.x * 0.5
	var note := palette.accent if _status.puzzle_waiting() else palette.soft
	_draw_column(
		0.0, y, EXPEDITION, _status.expedition_line(), _status.expedition_note(), palette.soft
	)
	_draw_column(half, y, PUZZLE, SoloStatus.PUZZLE, _status.puzzle_note(), note)


func _draw_column(
	x: float, y: float, label: String, line: String, note: String, note_color: Color
) -> void:
	var palette := SandPalette.today()
	var room := size.x * 0.5 - COLUMN_GAP
	var left := HORIZONTAL_ALIGNMENT_LEFT
	var small := _layout.note_font
	SandText.line(self, label, Vector2(x, y), small, palette.soft)
	SandText.line(
		self, line, Vector2(x, y + LINE_DROP), _layout.body_font, palette.text, left, room
	)
	var rows := SandText.lines(note, small, room)
	for i in rows.size():
		var at := Vector2(x, y + NOTE_DROP + NOTE_STEP * i)
		SandText.line(self, rows[i], at, small, note_color, left, room)


## 縦: 上下に積む。
func _draw_stacked(y: float, palette: SandPalette) -> void:
	var body := _layout.body_font
	var small := _layout.note_font
	var left := HORIZONTAL_ALIGNMENT_LEFT
	var line := _status.expedition_line()
	var used := SandText.line(self, line, Vector2(0.0, y), body, palette.text, left, size.x)
	if _status.run != null:
		var at := Vector2(used + PORTRAIT_NOTE_GAP, y)
		SandText.line(self, _status.expedition_note(), at, small, palette.soft, left, size.x - at.x)
	SandText.line(self, PUZZLE, Vector2(0.0, y + PORTRAIT_PUZZLE_DROP), body, palette.text)
	var note := _status.puzzle_note()
	if note.is_empty():
		note = SoloStatus.PUZZLE
	var color := palette.accent if _status.puzzle_waiting() else palette.soft
	var foot := Vector2(0.0, y + PORTRAIT_NOTE_DROP)
	SandText.line(self, note, foot, small, color, left, size.x)
