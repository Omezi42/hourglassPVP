class_name CardWall
extends Control
## 札の一覧(GameDesign.md 9章)。見えている段の札だけを作り、送るのに合わせて使い回す
## (札は254枚あり、全部を置くと部品と絵の控えが端末の記憶を使い切るため)。

signal picked(tile: CardTile)
signal aimed(tile: CardTile)
signal left
signal lifted(tile: CardTile, at: Vector2)

const BAR_ROOM := 16.0
## 見えている範囲の上下に、先に作っておく段。
const SPARE_ROWS := 1
## 札の影・器・枚数の印が、札の上下へはみ出す量(いちばん大きいもので11)と、触れて浮くぶんを覆う余り
## (札の1単位に対する比)。並びの隙間より大きくすると、止まっているときも次の段を描いてしまう。
const SPILL := 14.0
## 面の絵を控えておく枚数。超えたら、見えなくなって久しい札の絵から手放す。
const KEEP := 96

## 札の枚数の印を入れる: `func(tile: CardTile)`。
var dress := Callable()
var _cards: Array[CardData] = []
var _columns := 1
var _gap := Vector2.ZERO
var _unit := 1.0
var _name_only := false
var _tiles: Dictionary[int, CardTile] = {}
var _idle: Array[CardTile] = []
## 絵を頼んだ札(古い順)。
var _seen: Array[CardData] = []
var _scroll := ScrollContainer.new()
var _field := Control.new()


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_field.mouse_filter = Control.MOUSE_FILTER_PASS
	_scroll.add_child(_field)
	add_child(_scroll)
	TouchScroll.enable(_scroll)
	_scroll.get_v_scroll_bar().value_changed.connect(func(_value: float) -> void: _sync())
	# 画面が出ると、Godot が中の部品をすべて描く側へ戻す。
	visibility_changed.connect(_skip_unseen, CONNECT_DEFERRED)


func arrange(area: Rect2, columns: int, gap: Vector2, name_only := false) -> void:
	position = area.position
	size = area.size
	_scroll.size = area.size
	_columns = columns
	_gap = gap
	_name_only = name_only
	_unit = (area.size.x - BAR_ROOM - gap.x * (columns - 1)) / columns / CardFaceInk.WIDTH
	SandScroll.dress(_scroll, 1.0, true)
	_rebuild()


## `count` 枚を `wide` の幅へ並べたときの高さ。
static func tall_of(count: int, wide: float, columns: int, gap: Vector2) -> float:
	var one := (wide - BAR_ROOM - gap.x * (columns - 1)) / columns / CardFaceInk.WIDTH
	return ceili(count / float(columns)) * (CardFaceInk.REST_HEIGHT * one + gap.y) + gap.y


func show_cards(cards: Array[CardData]) -> void:
	_cards = cards
	_scroll.scroll_vertical = 0
	_rebuild()


## 枚数の印だけを入れ直す。
func refresh() -> void:
	for tile: CardTile in _tiles.values():
		dress.call(tile)


## いま見えている札。無ければ null。
func tile_of(card: CardData) -> CardTile:
	var tile: CardTile = _tiles.get(_cards.find(card))
	if tile == null or not get_global_rect().intersects(tile.get_global_rect()):
		return null
	return tile


func unit() -> float:
	return _unit


func _pitch() -> Vector2:
	return Vector2(CardFaceInk.WIDTH, CardFaceInk.REST_HEIGHT) * _unit + _gap


func _rebuild() -> void:
	for index: int in _tiles.keys():
		_put_away(index)
	var rows := ceili(_cards.size() / float(_columns))
	_field.custom_minimum_size = Vector2(size.x - BAR_ROOM, rows * _pitch().y + _gap.y)
	_sync()


func _sync() -> void:
	if _cards.is_empty() or size.y <= 0.0:
		return
	var pitch := _pitch()
	var top := floori(_scroll.scroll_vertical / pitch.y) - SPARE_ROWS
	var bottom := floori((_scroll.scroll_vertical + size.y) / pitch.y) + SPARE_ROWS
	var first := maxi(top, 0) * _columns
	var last := mini((bottom + 1) * _columns, _cards.size()) - 1
	for index: int in _tiles.keys():
		if (index < first or index > last) and not _tiles[index].touched:
			_put_away(index)
	for index in range(first, last + 1):
		if not _tiles.has(index):
			_bring(index)
	_skip_unseen()


## 先に作っておいた段は、見えるまで画面へ描かせない(枠で切られて見えないのに、描く手間は見えている札と同じため)。
## `visible` は変えない(指が置かれた札まで隠すと、送っている指が途切れる)。
func _skip_unseen() -> void:
	var seen := Rect2(0.0, _scroll.scroll_vertical, size.x, size.y).grow(SPILL * _unit)
	for tile: CardTile in _tiles.values():
		var shown := seen.intersects(Rect2(tile.position, tile.size))
		RenderingServer.canvas_item_set_visible(tile.get_canvas_item(), shown)


func _bring(index: int) -> void:
	var tile: CardTile
	if _idle.is_empty():
		tile = CardTile.new()
		tile.picked.connect(picked.emit)
		tile.aimed.connect(aimed.emit)
		tile.left.connect(left.emit)
		tile.lifted.connect(lifted.emit)
		_field.add_child(tile)
	else:
		tile = _idle.pop_back()
	_tiles[index] = tile
	tile.show_card(_cards[index], _unit, _name_only)
	_remember(_cards[index], tile.size)
	tile.position = Vector2(index % _columns, index / _columns) * _pitch() + Vector2(0.0, _gap.y)
	tile.visible = true
	if dress.is_valid():
		dress.call(tile)


func _remember(card: CardData, tile_size: Vector2) -> void:
	_seen.erase(card)
	_seen.append(card)
	while _seen.size() > KEEP:
		CardFaceArt.release(
			_seen.pop_front(), tile_size, tile_size.x * ScreenOrientation.pixel_scale()
		)


func _put_away(index: int) -> void:
	var tile := _tiles[index]
	_tiles.erase(index)
	tile.visible = false
	_idle.append(tile)
