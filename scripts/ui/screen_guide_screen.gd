class_name ScreenGuideScreen
extends LearnPager
## 「画面の見かた」(GameDesign.md 20章)。止めた本物の対局画面のうち、選んだ所だけを明るく残して寄り、
## 横に見出しと文を置く。
##
## 遊び方(16章)がルールを扱うのに対し、ここは画面に出ている物の意味だけを扱う。

signal rules_requested

const TITLE := "画面の見かた"
const RULES := "遊び方"
const BOARD := Rect2(56.0, 92.0, 704.0, 396.0)
const PORTRAIT_BOARD := Rect2(24.0, 116.0, 387.0, 688.0)

var _scene := GuideScene.whole()
var _board := GuideBoard.new()


func _init() -> void:
	super("guide", TITLE)
	middle.add_child(_board)
	_link(RULES, rules_requested)


func _plan_of(to_portrait: bool) -> Plan:
	var plan := Plan.new()
	if to_portrait:
		upright(plan)
		plan.heading_at = Vector2(432.0, 158.0)
		plan.heading_px = 38
		plan.body_px = 22
		plan.body_drop = 14.0
		plan.room = 266.0
		return plan
	plan.heading_at = Vector2(796.0, 142.0)
	plan.heading_px = 50
	plan.body_px = 21
	plan.room = 430.0
	return plan


func _words() -> Array[String]:
	var found: Array[String] = []
	for entry in ScreenGuideEntries.ENTRIES:
		found.append(entry["title"])
	return found


func _heading() -> String:
	return ScreenGuideEntries.ENTRIES[page]["title"]


func _body() -> String:
	return ScreenGuideEntries.ENTRIES[page]["body"]


func _show_page(way: int) -> void:
	_board.show_part(_scene, ScreenGuideEntries.ENTRIES[page]["region"], way != 0)


func _compose() -> void:
	var area := PORTRAIT_BOARD if portrait else BOARD
	_board.position = area.position
	_board.custom_minimum_size = area.size
	_board.size = area.size
	super()


func _paint_heading(shape: PaintedShape, row: String, at: Vector2) -> void:
	SandText.title(shape, row, at, _plan.heading_px, SandPalette.today().text)
