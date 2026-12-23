class_name ReadCard
extends Control
## 読む大きさの札を1枚、動かさずに置く(手札で読む札と同じ `HandCard`)。

var _card: HandCard


func _init(card: CardData, broad: float) -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_card = HandCard.new(card)
	_card.set_words(CardWords.paragraphs(card))
	_card.unit = broad / CardFaceInk.WIDTH
	_card.open_unit = _card.unit
	_card.open = 1.0
	custom_minimum_size = Vector2(broad, CardFaceInk.height(card, 1.0) * _card.unit)
	_card.position = custom_minimum_size * 0.5
	add_child(_card)


func _ready() -> void:
	_card.lay()
