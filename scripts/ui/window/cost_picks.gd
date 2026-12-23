class_name CostPicks
extends HBoxContainer
## コストで選ぶ並び。札の隅と同じ青い菱形を並べ、選ぶとほかが沈む。もう一度押すと外れる。

signal picked(cost: int)

const STEP := 40.0

## 0なら、どのコストも選んでいない。
var chosen := 0:
	set(value):
		chosen = value
		for gem: Gem in get_children():
			gem.lit = chosen == 0 or chosen == gem.cost


class Gem:
	extends SandTap
	const RADIUS := 14.0
	const GROW := 1.5
	const SUNK := Color(0.44, 0.42, 0.5)

	var cost := 0
	var lit := true:
		set(value):
			lit = value
			queue_redraw()
	var _unit := 1.0

	func _init(value: int, unit: float) -> void:
		super()
		cost = value
		_unit = unit
		custom_minimum_size = Vector2(STEP * unit, SandChoice.row())

	func _draw() -> void:
		SandMarks.number(
			self,
			TextGlyphs.ui_font(),
			size * 0.5,
			(RADIUS + GROW * (_hover - _press)) * _unit,
			cost,
			SandPalette.cost,
			SandPalette.today().plate_low,
			true,
			Color.WHITE if lit else SUNK.lerp(Color.WHITE, _hover * 0.5)
		)


func _init(costs: Array[int], now: int, unit: float) -> void:
	add_theme_constant_override("separation", 0)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	for cost in costs:
		var gem := Gem.new(cost, unit)
		gem.pressed.connect(_on_pressed.bind(cost))
		add_child(gem)
	chosen = now


func _on_pressed(cost: int) -> void:
	chosen = 0 if chosen == cost else cost
	picked.emit(chosen)
