class_name PuzzleIndex
extends SandWindow
## 問題を題名で探す窓(GameDesign.md 24章)。番号・題名・解いたかを文字で並べる。横は2列。

signal picked(stage: PuzzleStageData)

const TITLE := "問題の一覧"
const WIDE := 980.0
const COLUMN_GAP := 40.0

var _solved: Dictionary = {}
var _now: PuzzleStageData


func _init() -> void:
	super()
	title = TITLE
	wide = WIDE


func open(solved: Dictionary, now: PuzzleStageData) -> void:
	_solved = solved
	_now = now
	rise()


func _fill() -> void:
	var stages := PuzzleLibrary.all_stages()
	var columns := 1 if portrait else 2
	var sheet := HBoxContainer.new()
	sheet.add_theme_constant_override("separation", px(COLUMN_GAP))
	body.add_child(sheet)
	var broad := (room() - px(COLUMN_GAP) * (columns - 1)) / columns
	var tall := ceili(stages.size() / float(columns))
	for start in range(0, stages.size(), tall):
		var column := VBoxContainer.new()
		column.add_theme_constant_override("separation", 0)
		sheet.add_child(column)
		for i in range(start, mini(start + tall, stages.size())):
			var row := PuzzleIndexRow.new(i + 1, stages[i], _solved.has(stages[i].id), broad, unit)
			row.chosen = stages[i] == _now
			row.pressed.connect(_pick.bind(stages[i]))
			column.add_child(row)


func _pick(stage: PuzzleStageData) -> void:
	close()
	picked.emit(stage)
