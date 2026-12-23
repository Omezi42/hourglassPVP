class_name CardDeckPeek
extends Control
## デッキ一覧の「30枚を見る」(GameDesign.md 9章「デッキ一覧」)。夜の色を掛けた上へ、30枚を手札と同じ札で
## 横10×縦3(縦画面は6×5)に並べる。

const NIGHT_ALPHA := 0.97
const SUMMARY := "%d枚    平均コスト %.1f"
const CLOSE := "閉じる"
const NAME_AT := Vector2(32.0, 72.0)
const NAME_PX := 34
const NOTE_PX := 18
const NOTE_GAP := 26.0
const SPREAD := Rect2(30.0, 108.0, 1220.0, 486.0)
const COLUMNS := 10
const GAP := Vector2(8.0, 11.0)
const CLOSE_RECT := Rect2(540.0, 632.0, 200.0, 54.0)
const CLOSE_PX := 20
const PORTRAIT_NAME_AT := Vector2(32.0, 104.0)
const PORTRAIT_NAME_PX := 46
const PORTRAIT_NOTE_AT := Vector2(33.0, 148.0)
const PORTRAIT_NOTE_PX := 23
const PORTRAIT_SPREAD := Rect2(26.0, 196.0, 668.0, 850.0)
const PORTRAIT_CLOSE_RECT := Rect2(220.0, 1120.0, 280.0, 84.0)
const PORTRAIT_CLOSE_PX := 28
const PORTRAIT_COLUMNS := 6
const PORTRAIT_GAP := Vector2(9.0, 20.0)

var _deck_name := ""
var _note := ""
var _portrait := false
var _night := ColorRect.new()
var _face := Control.new()
var _spread := CardSpread.new()
var _close := SandSlab.make(CLOSE, CLOSE_RECT.size, CLOSE_PX)


func _ready() -> void:
	visible = false
	for part: Control in [self, _night, _face]:
		part.anchor_right = 1.0
		part.anchor_bottom = 1.0
	_night.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_night)
	_face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_face.draw.connect(_draw_head)
	add_child(_face)
	_face.add_child(_spread)
	_close.pressed.connect(close)
	_face.add_child(_close)
	EscClose.attach(self, close)
	_layout()


func open(deck_name: String, cards: Array) -> void:
	_deck_name = deck_name
	_note = SUMMARY % [cards.size(), DeckSlot.average(cards)]
	_spread.show_cards(cards)
	_night.color = Color(SandPalette.today().plate_low, NIGHT_ALPHA)
	_face.queue_redraw()
	ModalMotion.show(self, _face)


func close() -> void:
	ModalMotion.hide(self, _face, _spread.clear)


func apply_orientation(portrait: bool) -> void:
	_portrait = portrait
	if is_node_ready():
		_layout()


func _layout() -> void:
	if _portrait:
		_spread.arrange(PORTRAIT_SPREAD, PORTRAIT_COLUMNS, PORTRAIT_GAP, true)
	else:
		_spread.arrange(SPREAD, COLUMNS, GAP)
	var button := PORTRAIT_CLOSE_RECT if _portrait else CLOSE_RECT
	_close.position = button.position
	_close.custom_minimum_size = button.size
	_close.size = button.size
	_close.font_size = PORTRAIT_CLOSE_PX if _portrait else CLOSE_PX
	_face.queue_redraw()


func _draw_head() -> void:
	var palette := SandPalette.today()
	var at := PORTRAIT_NAME_AT if _portrait else NAME_AT
	var px := PORTRAIT_NAME_PX if _portrait else NAME_PX
	var wide := SandText.line(_face, _deck_name, at, px, palette.text)
	if _portrait:
		SandText.line(_face, _note, PORTRAIT_NOTE_AT, PORTRAIT_NOTE_PX, palette.soft)
	else:
		SandText.line(_face, _note, at + Vector2(wide + NOTE_GAP, 0.0), NOTE_PX, palette.soft)
