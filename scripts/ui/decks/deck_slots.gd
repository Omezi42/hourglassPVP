class_name DeckSlots
extends Control
## 手前の砂に並んだデッキ(GameDesign.md 9章「デッキ一覧」)。1段に収まらないときは小さくして2段にし、
## それでも収まらなければ縦に送る。並び替えと削除では、残りが新しい位置へ滑る。

signal chosen(index: int)
signal create_pressed
signal move_pressed(index: int, offset: int)

const AREA := Rect2(40.0, 566.0, 1200.0, 154.0)
const PORTRAIT_AREA := Rect2(24.0, 866.0, 684.0, 406.0)
const COLUMNS := 4
const PORTRAIT_COLUMNS := 2
const GLIDE_SECONDS := 0.22
const VANISH_SECONDS := 0.15
## 大きさ・足元・器の高さ・名前・名前の字・2行目の高さ・2行目の字・印の高さ。
const BIG := [
	Vector2(298.0, 146.0), Vector2(58.0, 124.0), 104.0, Vector2(122.0, 78.0), 22, 107.0, 15, 119.0
]
const SMALL := [
	Vector2(298.0, 76.0), Vector2(46.0, 70.0), 66.0, Vector2(92.0, 35.0), 19, 58.0, 14, 66.0
]
const TALL := [
	Vector2(338.0, 134.0),
	Vector2(54.0, 122.0),
	108.0,
	Vector2(117.0, 66.0),
	28,
	102.0,
	21,
	114.0,
]

var _portrait := false
var _slots: Array[DeckSlot] = []
var _new_slot: DeckSlot
var _index := -1
var _sorting := false
var _scroll := ScrollContainer.new()
var _field := Control.new()


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_field.mouse_filter = Control.MOUSE_FILTER_PASS
	_scroll.add_child(_field)
	add_child(_scroll)
	TouchScroll.enable(_scroll)


## 並べ直す。`picking` のときは「新しく作る」を置かず、使えないデッキを暗くする。
func show_decks(decks: Array, index: int, picking: bool, last_used: int) -> void:
	for child in _field.get_children():
		_field.remove_child(child)
		child.queue_free()
	_slots.clear()
	_new_slot = null
	for i in decks.size():
		var slot := DeckSlot.make(decks[i])
		slot.last_used = i == last_used
		slot.faded = picking and slot.shortage > 0
		_wire(slot)
		_slots.append(slot)
	if not picking:
		_new_slot = DeckSlot.make_new()
		_new_slot.pressed.connect(create_pressed.emit)
		_field.add_child(_new_slot)
	choose(index)
	_lay(false)
	_reveal.call_deferred()


func _wire(slot: DeckSlot) -> void:
	slot.pressed.connect(func() -> void: chosen.emit(_slots.find(slot)))
	slot.move_pressed.connect(func(way: int) -> void: move_pressed.emit(_slots.find(slot), way))
	_field.add_child(slot)


func choose(index: int) -> void:
	_index = index
	for i in _slots.size():
		_slots[i].chosen = i == index


func arrange(portrait: bool) -> void:
	_portrait = portrait
	var area := PORTRAIT_AREA if portrait else AREA
	position = area.position
	size = area.size
	_scroll.size = area.size
	SandScroll.dress(_scroll)
	_lay(false)
	_reveal.call_deferred()


## 並び替えの矢印を出す・しまう。
func sort_mode(on: bool) -> void:
	_sorting = on
	if _new_slot != null:
		_new_slot.visible = not on
	_mark_moves()


func _mark_moves() -> void:
	for i in _slots.size():
		_slots[i].show_moves(_sorting, i > 0, i < _slots.size() - 1)


## 2つを入れ替える。
func swap(a: int, b: int) -> void:
	var held := _slots[a]
	_slots[a] = _slots[b]
	_slots[b] = held
	if _index == a or _index == b:
		choose(a + b - _index)
	_lay(true)
	_mark_moves()
	_scroll.ensure_control_visible(held)


## 1つを砂へ沈めて消し、残りを詰める。
func vanish(index: int) -> void:
	var gone := _slots[index]
	_slots.remove_at(index)
	gone.disabled = true
	var tween := gone.create_tween().set_parallel()
	tween.tween_property(gone, "position:y", gone.position.y + gone.look.tall, VANISH_SECONDS)
	tween.tween_property(gone, "modulate:a", 0.0, VANISH_SECONDS)
	tween.chain().tween_callback(gone.queue_free)
	_lay(true)


func _lay(moving: bool) -> void:
	var all: Array[DeckSlot] = _slots.duplicate()
	if _new_slot != null:
		all.append(_new_slot)
	var columns := PORTRAIT_COLUMNS if _portrait else COLUMNS
	var numbers: Array = TALL
	if not _portrait:
		numbers = BIG if all.size() <= COLUMNS else SMALL
	var look := DeckSlot.Look.make(numbers)
	for i in all.size():
		var at := Vector2(i % columns, i / columns) * look.size
		all[i].fit(look)
		if moving:
			all[i].glide(at, GLIDE_SECONDS)
		else:
			all[i].position = at
	var rows := ceili(all.size() / float(columns))
	_field.custom_minimum_size = Vector2(columns * look.size.x, rows * look.size.y)


func _reveal() -> void:
	if _index >= 0 and _index < _slots.size() and is_inside_tree():
		_scroll.ensure_control_visible(_slots[_index])
