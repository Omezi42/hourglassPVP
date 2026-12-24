class_name WordWindow
extends SandWindow
## 語の窓(GameDesign.md 17章「図鑑の1枚からの用語ポップ」)。押した語の説明・実演と、その語を持つカード。
## ここから辞書へ移る導線は置かない。

const WIDE := 700.0
const OWNERS := "この能力を持つカード %d種"
const NOBODY := "この能力を持つカードは、まだありません"
const START_SECONDS := 0.3
const DEMO_WIDE := 372.0
const PORTRAIT_DEMO_WIDE := 560.0
const COLUMNS := 8
const PORTRAIT_COLUMNS := 5
## 札の一覧の高さの上限。超えるぶんは中で送る。
const WALL_TALL := 150.0
const PORTRAIT_WALL_TALL := 380.0
const WALL_GAP := Vector2(8.0, 10.0)
const NOTE_PX := 15

var _entry: Dictionary
var _frame: DemoFrame
var _reader := CardReader.new()


func _init() -> void:
	super()
	wide = WIDE
	add_child(_reader)


func open(entry: Dictionary) -> void:
	_entry = entry
	title = KeywordEntries.title(entry)
	rise()


func _fill() -> void:
	say(KeywordEntries.description(_entry))
	var demo := KeywordEntries.demo(_entry)
	_frame = null
	if not demo.is_empty():
		_frame = DemoFrame.new()
		_frame.fit(PORTRAIT_DEMO_WIDE if portrait else DEMO_WIDE)
		_frame.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		gap(2.0)
		body.add_child(_frame)
		_frame.show_card(demo["card"], int(demo["kind"]), START_SECONDS)
		gap(2.0)
	var cards := KeywordEntries.cards_with(_entry)
	say(NOBODY if cards.is_empty() else OWNERS % cards.size(), NOTE_PX, true)
	if cards.is_empty():
		return
	var columns := PORTRAIT_COLUMNS if portrait else COLUMNS
	var whole := CardWall.tall_of(cards.size(), room(), columns, WALL_GAP)
	var place := Control.new()
	place.custom_minimum_size.y = minf(whole, PORTRAIT_WALL_TALL if portrait else WALL_TALL)
	body.add_child(place)
	var wall := CardWall.new()
	place.add_child(wall)
	var area := Rect2(0.0, 0.0, room(), place.custom_minimum_size.y)
	wall.arrange(area, columns, WALL_GAP, true)
	wall.aimed.connect(
		func(tile: CardTile) -> void: _reader.show_card(tile.card, tile.get_global_rect())
	)
	wall.left.connect(_reader.leave)
	wall.show_cards(cards)


func close() -> void:
	_reader.hide_now()
	if _frame != null:
		_frame.stop()
	super()
