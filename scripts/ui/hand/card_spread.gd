class_name CardSpread
extends Control
## 札をまとめて見せるだけの並び(「30枚を見る」)。手札と同じ札を、コスト順にすき間なく敷く。押せない。

var _columns := 1
var _gap := Vector2.ZERO
var _name_only := false
var _tiles: Array[CardTile] = []


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func arrange(area: Rect2, columns: int, gap: Vector2, name_only := false) -> void:
	position = area.position
	size = area.size
	_columns = columns
	_gap = gap
	_name_only = name_only
	_lay()


func show_cards(cards: Array) -> void:
	clear()
	var sorted := cards.duplicate()
	sorted.sort_custom(CardLibrary.compare_by_cost)
	for card: CardData in sorted:
		var tile := CardTile.new()
		tile.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tile.card = card
		_tiles.append(tile)
		add_child(tile)
	_lay()


## 札と、面の絵の控えを手放す。
func clear() -> void:
	for tile in _tiles:
		var card := tile.card
		var shown := tile.size
		tile.free()
		CardFaceArt.release(card, shown, shown.x * ScreenOrientation.pixel_scale())
	_tiles.clear()


func _lay() -> void:
	if _tiles.is_empty():
		return
	var unit := (size.x - _gap.x * (_columns - 1)) / _columns / CardFaceInk.WIDTH
	for i in _tiles.size():
		_tiles[i].show_card(_tiles[i].card, unit, _name_only)
		_tiles[i].position = Vector2(i % _columns, i / _columns) * (_tiles[i].size + _gap)
