class_name HomeSolo
extends SandTap
## 空に書いた「ソロモード」(GameDesign.md 9章)。越えた関門の粒と、関門・リーサルパズルの状態。全体が1つのボタン。

const TITLE := "ソロモード"
const GATES := "関門"
const PUZZLE := "リーサルパズル"
const BASELINE := 0.36
const TITLE_SHIFT := 0.10
const TITLE_TRACKING := 1.0
const CHEVRON_GAP := 16.0
const CHEVRON := 0.24
const CHEVRON_SLIDE := 5.0
const PRESS_SINK := 2.0
const LIGHT := 4.0
const PORTRAIT_LIGHT := 4.6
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
	var lights := _layout.light_area
	lights.position.y += top
	var radius := PORTRAIT_LIGHT if _layout.portrait else LIGHT
	GateLights.draw_all(self, lights, SoloGateLibrary.all_gates().size(), radius, _status.uid)
	if _layout.portrait:
		_draw_stacked(top + PORTRAIT_STATUS_TOP, palette)
	else:
		_draw_columns(top + STATUS_TOP, palette)


## 横: 関門とリーサルパズルを左右に並べる。
func _draw_columns(y: float, palette: SandPalette) -> void:
	var half := size.x * 0.5
	var note := palette.accent if _status.puzzle_waiting() else palette.soft
	_draw_column(0.0, y, GATES, _status.gate_line(), _status.gate_note(), palette.soft)
	var rows := _draw_column(half, y, PUZZLE, SoloStatus.PUZZLE, _status.puzzle_note(), note)
	var at := Vector2(half, y + NOTE_DROP + NOTE_STEP * rows)
	_draw_tail(at)


## 状態を書いた行の数を返す。
func _draw_column(
	x: float, y: float, label: String, line: String, note: String, note_color: Color
) -> int:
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
	return rows.size()


## 縦: 上下に積む。
func _draw_stacked(y: float, palette: SandPalette) -> void:
	var body := _layout.body_font
	var small := _layout.note_font
	var left := HORIZONTAL_ALIGNMENT_LEFT
	var used := SandText.line(self, _status.gate_line(), Vector2(0.0, y), body, palette.text)
	var at := Vector2(used + PORTRAIT_NOTE_GAP, y)
	SandText.line(self, _status.gate_note(true), at, small, palette.soft, left, size.x - at.x)
	var head := Vector2(0.0, y + PORTRAIT_PUZZLE_DROP)
	head.x = SandText.line(self, PUZZLE, head, body, palette.text) + PORTRAIT_NOTE_GAP
	_draw_tail(head)
	var note := _status.puzzle_note()
	if note.is_empty():
		note = SoloStatus.PUZZLE
	var color := palette.accent if _status.puzzle_waiting() else palette.soft
	var foot := Vector2(0.0, y + PORTRAIT_NOTE_DROP)
	SandText.line(self, note, foot, small, color, left, size.x)


## 今日の1問の状態に添える語(「3日連続」「次は0:00」)。
func _draw_tail(at: Vector2) -> void:
	var tail := _status.puzzle_tail()
	if not tail.is_empty():
		SandText.line(self, tail, at, _layout.note_font, SandPalette.today().text)
