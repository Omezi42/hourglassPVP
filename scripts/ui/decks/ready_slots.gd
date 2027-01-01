class_name ReadySlots
extends DeckSlots
## 用意されたデッキの並び(GameDesign.md 9章「用意されたデッキ」)。いま選んでいる弾の2〜3個だけを大きく置く。

const COLUMNS_READY := 3
## 横は器の右に、縦は器の真下に名前を置く。数字の並びは `DeckSlots` と同じ。
const WIDE := [Vector2(400.0, 150.0), Vector2(84.0, 134.0), 124.0, Vector2(164.0, 76.0), 42, 16]
const UPRIGHT := [
	Vector2(228.0, 318.0), Vector2(114.0, 226.0), 196.0, Vector2(114.0, 267.0), 42, 21
]
## 縦で、弾の字のぶん下げる量。
const PORTRAIT_DROP := 78.0
## 弾を替えたとき、進む側から滑り込む。
const SLIDE := 60.0
const SLIDE_SECONDS := 0.2

var _slide: Tween


## `way` は進んだ向き。0 なら動かさない。
func show_group(rows: Array, index: int, way: int) -> void:
	_clear()
	for row: Dictionary in rows:
		var slot := DeckSlot.make(row)
		_wire(slot)
		_slots.append(slot)
	choose(index)
	_lay(false)
	if _slide != null and _slide.is_valid():
		_slide.kill()
	_scroll.position.x = SLIDE * way
	_scroll.modulate.a = 1.0 if way == 0 else 0.0
	if way == 0:
		return
	_slide = create_tween().set_parallel()
	_slide.set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	_slide.tween_property(_scroll, "position:x", 0.0, SLIDE_SECONDS)
	_slide.tween_property(_scroll, "modulate:a", 1.0, SLIDE_SECONDS)


func _lay(_moving: bool) -> void:
	var look := DeckSlot.Look.make(UPRIGHT if _portrait else WIDE)
	var from := Vector2.ZERO
	if _portrait:
		from = Vector2((size.x - look.size.x * _slots.size()) * 0.5, PORTRAIT_DROP)
	for i in _slots.size():
		var at := Vector2(i % COLUMNS_READY, i / COLUMNS_READY)
		_slots[i].fit(look)
		_slots[i].position = from + at * look.size
	var rows := ceili(_slots.size() / float(COLUMNS_READY))
	_field.custom_minimum_size = Vector2(size.x, from.y + rows * look.size.y)
