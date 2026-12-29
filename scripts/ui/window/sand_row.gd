class_name SandRow
extends SandTap
## 板の上の、押せる1行。左に名前と1行の説明、右に印(「いまの設定」)か、中身の砂時計。
## 押すと先へ進む行には「›」を付け、その場で選ぶ行(`picks`)は、選ぶと名前の下に太い線を引く。

const TALL := 84.0
const STACKED := 146.0
const NAME_BASE := 36.0
const NAME_PX := 23
const NOTE_BASE := 63.0
const NOTE_PX := 15
const MARK_PX := 14
const VESSEL := 58.0
const VESSEL_STEP := 54.0
const VESSEL_MAX := 6
const FOOT := 73.0
const STACKED_FOOT := 136.0
const RIGHT := 32.0
const RULE_ALPHA := 0.16
const LIFT := 4.0
const CHEVRON := 7.0
const NUDGE := 3.0
const LINE_DROP := 7.0
const LINE_WIDTH := 4.0

var chosen := false:
	set(value):
		chosen = value
		queue_redraw()
## その場で選ぶ行。
var picks := false
var _name := ""
var _note := ""
var _mark := ""
var _cards: Array[CardData] = []
var _unit := 1.0
## 砂時計を、文の右ではなく下に並べる。
var _stacked := false


func _init(heading: String, note: String, room: float, unit: float, mark := "") -> void:
	super()
	_name = heading
	_note = note
	_mark = mark
	_unit = unit
	custom_minimum_size = Vector2(room, TALL * unit)


## 中身の砂時計を並べる。`stacked` は文の下へ。
func hold(cards: Array[CardData], stacked := false, limit := VESSEL_MAX) -> SandRow:
	_cards = cards.slice(0, limit)
	_stacked = stacked
	if stacked:
		custom_minimum_size.y = STACKED * _unit
	return self


func _draw() -> void:
	var palette := SandPalette.today()
	# 中身を送る窓では、送りの帯のぶん行が広がる。字と器は板の余白の内側に収める。
	var room := custom_minimum_size.x
	draw_rect(Rect2(0.0, 0.0, room, 1.0), Color(palette.text, RULE_ALPHA))
	var ink := palette.accent if chosen else palette.text.lerp(palette.accent, _hover)
	var name_px := roundi(NAME_PX * _unit)
	var at := Vector2(0.0, NAME_BASE * _unit)
	var wide := SandText.title(self, _name, at, name_px, ink, _unit)
	if chosen:
		var bar := Rect2(0.0, at.y + LINE_DROP * _unit, wide, LINE_WIDTH * _unit)
		draw_rect(bar, palette.accent)
	var right := room - (0.0 if picks else RIGHT * _unit)
	var kept := 0.0 if _stacked else _cards.size() * VESSEL_STEP * _unit
	var note_at := Vector2(0.0, NOTE_BASE * _unit)
	var note_px := roundi(NOTE_PX * _unit)
	var start := HORIZONTAL_ALIGNMENT_LEFT
	SandText.line(self, _note, note_at, note_px, palette.soft, start, right - kept)
	if not picks:
		var tip := Vector2(room - (CHEVRON - NUDGE * _hover) * _unit, TALL * _unit * 0.5)
		SandText.chevron(self, tip, CHEVRON * _unit, ink)
	if not _mark.is_empty():
		var mark_px := roundi(MARK_PX * _unit)
		var end := Vector2(right, at.y)
		SandText.line(self, _mark, end, mark_px, palette.accent, HORIZONTAL_ALIGNMENT_RIGHT)
	_draw_cards(right)


func _draw_cards(right: float) -> void:
	var foot := (STACKED_FOOT if _stacked else FOOT) * _unit
	var rise := LIFT * _hover * (1.0 - _press) * _unit
	var step := VESSEL_STEP * _unit
	var first := step * 0.5 if _stacked else right - step * (_cards.size() - 0.5)
	for i in _cards.size():
		var at := Vector2(first + step * i, foot - rise)
		SandMarks.likeness(self, at, VESSEL * _unit, _cards[i])
