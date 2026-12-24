class_name ShopShelf
extends Control
## 砂に並ぶ同じ品種の品(GameDesign.md 21章)。横は1段で、収まらなければ横へ送る。縦は段に並べて縦へ送る。

signal picked(id: String)

const OWNED := "所持 %d / %d"
const AREA := Rect2(44.0, 566.0, 1192.0, 152.0)
const OWNED_AT := Vector2(56.0, 592.0)
const OWNED_PX := 16
const TOP := 34.0
const PX := 15
const PORTRAIT_AREA := Rect2(16.0, 838.0, 688.0, 442.0)
const PORTRAIT_OWNED_AT := Vector2(40.0, 868.0)
const PORTRAIT_OWNED_PX := 24
const PORTRAIT_TOP := 44.0
const PORTRAIT_PX := 21
const BAR_ROOM := 10.0
## 品1つの枠と絵の大きさ(横 / 縦)と、縦の列の数。
const CELL := {
	ShopCatalog.Kind.ICON: Vector2(79.0, 112.0),
	ShopCatalog.Kind.EMOTE: Vector2(196.0, 112.0),
	ShopCatalog.Kind.PLAYMAT: Vector2(196.0, 112.0),
}
const PICTURE := {
	ShopCatalog.Kind.ICON: Vector2(70.0, 70.0),
	ShopCatalog.Kind.EMOTE: Vector2(180.0, 68.0),
	ShopCatalog.Kind.PLAYMAT: Vector2(180.0, 68.0),
}
const PORTRAIT_COLUMNS := {
	ShopCatalog.Kind.ICON: 5,
	ShopCatalog.Kind.EMOTE: 2,
	ShopCatalog.Kind.PLAYMAT: 2,
}
const PORTRAIT_PICTURE := {
	ShopCatalog.Kind.ICON: Vector2(84.0, 84.0),
	ShopCatalog.Kind.EMOTE: Vector2(306.0, 76.0),
	ShopCatalog.Kind.PLAYMAT: Vector2(306.0, 86.0),
}
const PORTRAIT_ROW_ROOM := 60.0

var _goods: Array[ShopGood] = []
var _portrait := false
var _scroll := ScrollContainer.new()
var _field := Control.new()


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_field.mouse_filter = Control.MOUSE_FILTER_PASS
	_scroll.add_child(_field)
	add_child(_scroll)
	TouchScroll.enable(_scroll)


func show_goods(kind: ShopCatalog.Kind, ids: Array, chosen: String, portrait: bool) -> void:
	_portrait = portrait
	var area := PORTRAIT_AREA if portrait else AREA
	position = area.position
	size = area.size
	for good in _goods:
		good.queue_free()
	_goods.clear()
	var top := PORTRAIT_TOP if portrait else TOP
	_scroll.position = Vector2(0.0, top)
	_scroll.size = size - Vector2(0.0, top)
	_scroll.scroll_vertical = 0
	_scroll.scroll_horizontal = 0
	SandScroll.dress(_scroll)
	for id: String in ids:
		var good := ShopGood.new(kind, id)
		good.mouse_filter = Control.MOUSE_FILTER_PASS
		good.pressed.connect(picked.emit.bind(id))
		_field.add_child(good)
		_goods.append(good)
	if portrait:
		_lay_rows(kind)
	else:
		_lay_line(kind)
	choose(chosen, false)
	queue_redraw()


func _lay_line(kind: ShopCatalog.Kind) -> void:
	var cell: Vector2 = CELL[kind]
	var room := cell.x * _goods.size()
	var left := maxf((size.x - room) * 0.5, 0.0)
	for i in _goods.size():
		_goods[i].fit(cell, PICTURE[kind], PX)
		_goods[i].position = Vector2(left + cell.x * i, 0.0)
	_field.custom_minimum_size = Vector2(maxf(room, 0.0), cell.y)


func _lay_rows(kind: ShopCatalog.Kind) -> void:
	var columns: int = PORTRAIT_COLUMNS[kind]
	var picture: Vector2 = PORTRAIT_PICTURE[kind]
	var cell := Vector2((size.x - BAR_ROOM) / columns, picture.y + PORTRAIT_ROW_ROOM)
	for i in _goods.size():
		_goods[i].fit(cell, picture, PORTRAIT_PX)
		_goods[i].position = Vector2(cell.x * (i % columns), cell.y * floori(i / float(columns)))
	var rows := ceili(_goods.size() / float(columns))
	_field.custom_minimum_size = Vector2(cell.x * columns, cell.y * rows)


func choose(id: String, moving := true) -> void:
	for good in _goods:
		good.choose(good.id == id, moving)


## 買ったあとに、価格と明るさを読み直す。
func refresh() -> void:
	for good in _goods:
		good.refresh()
	queue_redraw()


func good_of(id: String) -> ShopGood:
	for good in _goods:
		if good.id == id:
			return good
	return null


func _draw() -> void:
	if _goods.is_empty():
		return
	var owned := _goods.filter(
		func(good: ShopGood) -> bool: return AccountService.owns(good.kind, good.id)
	)
	var at := (PORTRAIT_OWNED_AT if _portrait else OWNED_AT) - position
	var px := PORTRAIT_OWNED_PX if _portrait else OWNED_PX
	var words := OWNED % [owned.size(), _goods.size()]
	SandText.line(self, words, at, px, SandPalette.today().ink_soft)
