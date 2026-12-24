class_name PuzzleIndexRow
extends SandTap
## 問題の一覧の1行。番号・題名・「解いた」。

const TALL := 52.0
const BASE := 33.0
const NAME_X := 44.0
const PX := 19
const MARK_PX := 15
const MARK := "解いた"
const MARK_ROOM := 70.0
const RULE_ALPHA := 0.16

var chosen := false
var _number := 0
var _name := ""
var _solved := false
var _unit := 1.0


func _init(number: int, stage: PuzzleStageData, solved: bool, broad: float, unit: float) -> void:
	super()
	_number = number
	_name = stage.short_title()
	_solved = solved
	_unit = unit
	custom_minimum_size = Vector2(broad, TALL * unit)


func _draw() -> void:
	var palette := SandPalette.today()
	var room := custom_minimum_size.x
	draw_rect(Rect2(0.0, 0.0, room, 1.0), Color(palette.text, RULE_ALPHA))
	var ink := palette.accent if chosen else palette.text.lerp(palette.accent, _hover)
	var px := roundi(PX * _unit)
	var y := BASE * _unit
	SandText.line(self, str(_number), Vector2(0.0, y), px, palette.soft)
	var left := HORIZONTAL_ALIGNMENT_LEFT
	var name_room := room - (NAME_X + MARK_ROOM) * _unit
	SandText.line(self, _name, Vector2(NAME_X * _unit, y), px, ink, left, name_room)
	if _solved:
		var mark_px := roundi(MARK_PX * _unit)
		SandText.line(
			self, MARK, Vector2(room, y), mark_px, palette.soft, HORIZONTAL_ALIGNMENT_RIGHT
		)
