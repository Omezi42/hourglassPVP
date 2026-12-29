class_name CardPresetPicker
extends SandWindow
## 用意されたデッキから選ぶ窓(GameDesign.md 18章)。名前だけでは何のデッキか分からないため、狙いの1行と、
## 入っている砂時計を添える。

signal picked(preset_id: String)

const WIDE := 860.0
const TITLE := "用意されたデッキ"
const NOTE := "選ぶと、いまの並びと入れ替わります"


func _init() -> void:
	super()
	title = TITLE
	wide = WIDE


func open() -> void:
	rise()


func _fill() -> void:
	say(NOTE, CAPTION_PX, true)
	for preset in CardPresetDecks.PRESETS:
		var id: String = preset["id"]
		var row := SandRow.new(preset["name"], preset["summary"], room(), unit)
		row.hold(_vessels(id), portrait)
		row.pressed.connect(_on_pressed.bind(id))
		body.add_child(row)


## デッキの顔になる砂時計(コストの高い順に選び、軽い順に並べる)。
static func _vessels(preset_id: String) -> Array[CardData]:
	var cards: Array[CardData] = []
	for card: CardData in CardPresetDecks.deck_of(preset_id):
		if HourglassForms.has_vessel(card.art_key()) and not cards.has(card):
			cards.append(card)
	cards.sort_custom(func(a: CardData, b: CardData) -> bool: return a.cost > b.cost)
	cards = cards.slice(0, SandRow.VESSEL_MAX)
	cards.reverse()
	return cards


func _on_pressed(preset_id: String) -> void:
	close()
	picked.emit(preset_id)
