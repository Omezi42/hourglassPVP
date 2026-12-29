class_name RoomEntrance
extends RoomPart
## ルームマッチ画面の入口(GameDesign.md 11章)。左で部屋を作り、右でコードを入れて入る(縦は上と下)。

signal create_pressed
signal join_pressed
signal deck_pressed
signal time_limit_picked(enabled: bool)

const CREATE := "部屋を作る"
const JOIN := "参加する"
const DECK := "使用デッキ"
const CHANGE_DECK := "デッキを変更"
const TIME := "持ち時間"
const TIME_WORDS: Array[String] = ["あり", "なし"]
const TIME_NOTES := {
	true: "1手番につき60秒。手番が移るたびに戻ります",
	false: "放置した相手を時間切れで倒せなくなります",
}
const CREATE_NOTE := "コードを発行して友達を呼ぶ"
const JOIN_NOTE := "友達から受け取ったコードを入れる"
const LEFT_DIGITS := "あと%d桁"
const NOTE_LEADING := 1.35
const PROMPT := "ルームコード"
const REACH := Vector2(12.0, 26.0)

var tiles := CodeTiles.new()
var time_limit := true
var deck_name := ""
## デッキを1つも持っていないと、選び直せない。
var can_change_deck := true
## 作る・参加の通信を待つあいだ、押した板の字をこれへ替える。
var pending := ""
var pending_create := false
## 失敗のわけ。それぞれの見出しに添える1行と入れ替わる。
var create_trouble := ""
var join_trouble := ""
## ランクマッチで待っている人の1行(居なければ空)。
var crowd := ""
## 自分の砂時計が上に立つ。
var create_slab := SinkSlab.sinking(CREATE)
var _plan := Plan.new()
var _join := SinkSlab.sinking(JOIN)
var _deck := SandWord.make(CHANGE_DECK, SandWord.On.SAND)
var _time: SandChoice
var _pad: NumberPad
var _words := PaintedShape.new(_paint)


## 横と縦の座標の組。字の位置は足元の線。
class Plan:
	extends RefCounted
	var create := Rect2(44.0, 356.0, 560.0, 92.0)
	var join := Rect2(676.0, 356.0, 560.0, 92.0)
	var slab_px := 48
	var note_px := 17
	var create_title := Vector2(56.0, 156.0)
	var join_title := Vector2(688.0, 156.0)
	var title_px := 40
	var create_note := Vector2(156.0, 152.0)
	var join_note := Vector2(788.0, 152.0)
	var join_room := 436.0
	var line_px := 17
	var time_at := Vector2(56.0, 226.0)
	var time_px := Vector2i(17, 28)
	var time_note := Vector2(56.0, 300.0)
	var time_room := 380.0
	var tiles := Rect2(690.0, 190.0, 530.0, 122.0)
	var pad_at := Vector2(690.0, 494.0)
	var key := Vector2(80.0, 76.0)
	var columns := 5
	var deck_at := Vector2(56.0, 604.0)
	var deck_px := Vector2i(17, 30)
	var change_at := Vector2(56.0, 650.0)
	var change_px := 18
	var crowd_at := Vector2(56.0, 520.0)


static func _portrait_plan() -> Plan:
	var plan := Plan.new()
	plan.create = Rect2(24.0, 356.0, 672.0, 116.0)
	plan.join = Rect2(24.0, 1130.0, 672.0, 116.0)
	plan.slab_px = 52
	plan.note_px = 23
	plan.join_note = Vector2(40.0, 672.0)
	plan.join_room = 640.0
	plan.line_px = 24
	plan.time_at = Vector2(40.0, 220.0)
	plan.time_px = Vector2i(24, 38)
	plan.time_note = Vector2(40.0, 284.0)
	plan.time_room = 400.0
	plan.tiles = Rect2(40.0, 696.0, 640.0, 92.0)
	plan.pad_at = Vector2(40.0, 802.0)
	plan.key = Vector2(208.0, 72.0)
	plan.columns = 3
	plan.deck_at = Vector2(40.0, 552.0)
	plan.deck_px = Vector2i(23, 30)
	plan.change_at = Vector2(684.0, 552.0)
	plan.change_px = 24
	plan.crowd_at = Vector2(40.0, 606.0)
	return plan


func _init() -> void:
	super()
	tiles.make_editable(PROMPT)
	for part: CanvasItem in [_words, tiles, _deck]:
		add_child(part)
	planks.add_child(create_slab)


func _ready() -> void:
	tiles.submitted.connect(_on_join_pressed)
	tiles.code_changed.connect(func(_code: String) -> void: refresh())
	create_slab.pressed.connect(create_pressed.emit)
	_join.pressed.connect(_on_join_pressed)
	_deck.pressed.connect(deck_pressed.emit)


## 板に押される砂。画面が置いて渡す。
func sink_into(p_sand: PlankSand) -> void:
	sand = p_sand
	create_slab.sand = sand
	_join.sand = sand


func compose(to_portrait: bool) -> void:
	portrait = to_portrait
	_plan = _portrait_plan() if portrait else Plan.new()
	var zoom := HomeLayout.of(portrait).press_zoom()
	create_slab.lay_at(_plan.create, zoom)
	_join.lay_at(_plan.join, zoom)
	for slab: SinkSlab in [create_slab, _join]:
		slab.font_size = _plan.slab_px
		slab.note_font = _plan.note_px
		slab.note_below = portrait
		slab.note_is_reason = true
	# 縦の「参加する」は、砂の上に置いた板になる。
	var shelf: Control = self if portrait else planks
	if _join.get_parent() != shelf:
		if _join.get_parent() != null:
			_join.get_parent().remove_child(_join)
		shelf.add_child(_join)
	tiles.position = _plan.tiles.position
	tiles.size = _plan.tiles.size
	for old: Control in [_time, _pad]:
		if old != null:
			old.queue_free()
	_pad = NumberPad.make(tiles, _plan.key, _plan.columns)
	_pad.position = _plan.pad_at
	add_child(_pad)
	_time = SandChoice.new(TIME_WORDS, 0 if time_limit else 1, _plan.time_px.y, size.x, _unit())
	var caption := SandText.width_of(TIME, _plan.time_px.x) + _plan.time_px.x
	var drop := SandChoice.row() * 0.5 + _plan.time_px.y * SandWindow.BASELINE
	_time.position = _plan.time_at + Vector2(caption, -drop)
	_time.picked.connect(func(index: int) -> void: time_limit_picked.emit(index == 0))
	add_child(_time)
	var align := HORIZONTAL_ALIGNMENT_RIGHT if portrait else HORIZONTAL_ALIGNMENT_LEFT
	_deck.place(_plan.change_at, _plan.change_px, align, REACH if portrait else SandWord.REACH)
	refresh()


func _unit() -> float:
	return SandWindow.UNIT_PORTRAIT if portrait else 1.0


## いまの値に合わせて、押せるものと字を出し直す。
func refresh() -> void:
	if _pad == null:
		return
	var busy := not pending.is_empty()
	var left := tiles.digits - tiles.code.length()
	create_slab.label = pending if busy and pending_create else CREATE
	_join.label = pending if busy and not pending_create else JOIN
	create_slab.disabled = busy
	_join.disabled = busy or left > 0
	create_slab.note = (
		(create_trouble if not create_trouble.is_empty() else CREATE_NOTE) if portrait else ""
	)
	_join.note = LEFT_DIGITS % left if left > 0 and not busy else ""
	tiles.set_editable(not busy)
	_pad.set_disabled(busy)
	_time.chosen = 0 if time_limit else 1
	_deck.disabled = busy or not can_change_deck
	create_slab.queue_redraw()
	_join.queue_redraw()
	_words.repaint()


## 「参加する」は、打ち終えた欄の決定キーからも来る。
func _on_join_pressed() -> void:
	if not _join.disabled:
		join_pressed.emit()


func _paint(shape: PaintedShape) -> void:
	var palette := SandPalette.today()
	var left := HORIZONTAL_ALIGNMENT_LEFT
	var px := _plan.line_px
	if not portrait:
		SandText.title(shape, "作る", _plan.create_title, _plan.title_px, palette.text)
		SandText.title(shape, "入る", _plan.join_title, _plan.title_px, palette.text)
		_note(shape, create_trouble, CREATE_NOTE, _plan.create_note, palette.soft)
	SandText.line(shape, TIME, _plan.time_at, _plan.time_px.x, palette.soft)
	var at := _plan.time_note
	for row in SandText.paragraph(TIME_NOTES[time_limit], px, _plan.time_room):
		SandText.line(shape, row, at, px, palette.text)
		at.y += px * NOTE_LEADING
	_note(
		shape, join_trouble, JOIN_NOTE, _plan.join_note, palette.ink if portrait else palette.soft
	)
	at = _plan.deck_at
	var room := _plan.change_at.x if portrait else _plan.join.position.x
	if portrait:
		room -= SandText.width_of(CHANGE_DECK, _plan.change_px) + _plan.deck_px.x
	at.x += SandText.line(shape, DECK, at, _plan.deck_px.x, palette.ink_soft) + _plan.deck_px.x
	SandText.line(shape, deck_name, at, _plan.deck_px.y, palette.ink, left, room - at.x)
	SandText.line(shape, crowd, _plan.crowd_at, px, palette.ink_soft, left, room - _plan.crowd_at.x)


## 見出しに添える1行。失敗したときは、そのわけに替わる。
func _note(shape: PaintedShape, trouble: String, usual: String, at: Vector2, color: Color) -> void:
	var failed := not trouble.is_empty()
	var palette := SandPalette.today()
	var loud := palette.ink if portrait else palette.accent
	var text := trouble if failed else usual
	var align := HORIZONTAL_ALIGNMENT_LEFT
	SandText.line(shape, text, at, _plan.line_px, loud if failed else color, align, _plan.join_room)
