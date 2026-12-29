class_name PickCard
extends SandTap
## 読む大きさのまま選べる札。候補が少ないとき、触れて読む手間を挟まずに選ばせる。

const RISE := 6.0
const SHRINK := 0.03

var _face: ReadCard


func _init(card: CardData, broad: float) -> void:
	super()
	_face = ReadCard.new(card, broad)
	custom_minimum_size = _face.custom_minimum_size
	_face.pivot_offset = custom_minimum_size * 0.5
	add_child(_face)
	felt.connect(_lay)


func _lay() -> void:
	_face.position.y = -RISE * _hover * (1.0 - _press)
	_face.scale = Vector2.ONE * (1.0 - SHRINK * _press)
