class_name CardGrid
extends Control
## 窓の中に並べる札(砕けた砂・テーマの中身)。手札と同じ札で、触れると読む札が脇に立つ。

signal picked(index: int)

const UNKNOWN := "?"
const UNKNOWN_PX := 0.34
const UNKNOWN_ALPHA := 0.55
const CORNER := 0.05

var _tiles: Array[CardTile] = []


## `unknown` は、まだ見せられない札の数(伏せた札を並べる)。
func _init(
	cards: Array, columns: int, room: float, gap: float, reader: CardReader, unknown := 0
) -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var broad := (room - gap * (columns - 1)) / columns
	var shape := Vector2(broad, broad * CardFaceInk.REST_HEIGHT / CardFaceInk.WIDTH)
	for i in cards.size():
		var tile := CardTile.new()
		tile.show_card(cards[i], broad / CardFaceInk.WIDTH)
		tile.position = _spot(i, columns, shape, gap)
		tile.picked.connect(func(_tile: CardTile) -> void: picked.emit(i))
		tile.aimed.connect(
			func(aimed: CardTile) -> void: reader.show_card(aimed.card, aimed.get_global_rect())
		)
		tile.left.connect(reader.leave)
		add_child(tile)
		_tiles.append(tile)
	for i in unknown:
		var blank := PaintedShape.new(_paint_unknown.bind(shape))
		blank.position = _spot(cards.size() + i, columns, shape, gap)
		add_child(blank)
	var lines := ceili(float(cards.size() + unknown) / columns)
	custom_minimum_size = Vector2(room, lines * (shape.y + gap) - gap)


func mark(index: int, text: String) -> void:
	_tiles[index].mark = text


func _exit_tree() -> void:
	for tile in _tiles:
		CardFaceArt.release(tile.card, tile.size, tile.pixels())


static func _spot(index: int, columns: int, shape: Vector2, gap: float) -> Vector2:
	return Vector2(index % columns, index / columns) * (shape + Vector2.ONE * gap)


static func _paint_unknown(shape: PaintedShape, box: Vector2) -> void:
	var palette := SandPalette.today()
	var face := UiKit.rr(Rect2(Vector2.ZERO, box), box.x * CORNER)
	UiKit.fill(shape.get_canvas_item(), face, palette.plate_low)
	var px := roundi(box.x * UNKNOWN_PX)
	var at := box * 0.5 + Vector2(0.0, px * SandWindow.BASELINE)
	var ink := Color(palette.soft, UNKNOWN_ALPHA)
	SandText.line(shape, UNKNOWN, at, px, ink, HORIZONTAL_ALIGNMENT_CENTER)
