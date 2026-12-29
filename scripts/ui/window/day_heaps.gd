class_name DayHeaps
extends Control
## はじめの7日の砂の山(GameDesign.md 23章)。1日に1つ山ができ、今日のぶんはいちばん明るい。先の日は平らな砂のまま。
## 山の上にその日の中身を添える(先の日に何があるかを、初日から見せるため)。

const TALL := 112.0
const GROUND := 84.0
const HEAP := Vector2(0.86, 34.0)
const TODAY_HEAP := 46.0
const FLAT := 4.0
const STEPS := 14
const REWARD_GAP := 11.0
const REWARD_PX := 17
const DAY_DROP := 22.0
const DAY_PX := 14
const DAY := "%d日目"
const PAST_DARK := 0.34

## 受け取り終えた日の数。
var claimed := 0:
	set(value):
		claimed = value
		queue_redraw()
var _unit := 1.0


func _init(count: int, room: float, unit: float) -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_unit = unit
	claimed = count
	custom_minimum_size = Vector2(room, TALL * unit)


func _draw() -> void:
	var palette := SandPalette.today()
	var step := size.x / WelcomeDays.DAYS
	var ground := GROUND * _unit
	var middle := HORIZONTAL_ALIGNMENT_CENTER
	for i in WelcomeDays.DAYS:
		var day := i + 1
		var now := day == claimed + 1
		var tall := FLAT if day > claimed else HEAP.y
		if now:
			tall = TODAY_HEAP
		var dark := 0.0 if now else PAST_DARK
		var at := Vector2(step * (i + 0.5), ground)
		_draw_heap(at, Vector2(step * HEAP.x, tall * _unit), palette, dark)
		var ink := palette.text if now else palette.soft
		var above := at - Vector2(0.0, (tall + REWARD_GAP) * _unit)
		var reward := WelcomeDays.short_reward_text(day)
		SandText.line(self, reward, above, roundi(REWARD_PX * _unit), ink, middle)
		var below := at + Vector2(0.0, DAY_DROP * _unit)
		SandText.line(self, DAY % day, below, roundi(DAY_PX * _unit), ink, middle)


func _draw_heap(at: Vector2, box: Vector2, palette: SandPalette, dark: float) -> void:
	var points := PackedVector2Array()
	for i in STEPS + 1:
		var along := float(i) / STEPS
		var rise := pow(sin(PI * along), 2.0)
		points.append(at + Vector2((along - 0.5) * box.x, -rise * box.y))
	var stops := [[0.0, palette.sand_hi.darkened(dark)], [1.0, palette.sand_low.darkened(dark)]]
	UiKit.vgrad(get_canvas_item(), points, stops, true)
