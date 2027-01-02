class_name ClaimRow
extends Control
## 受け取るものの1行(ミッション・プレゼント)。左に中身と進み、右に砂色の「受け取る」。

## 押した瞬間に、押した場所を運ぶ(砂金はここから残高へ飛ぶ)。
signal claimed(from: Rect2)

const NAME_PX := 20
const NOTE_PX := 15
const NAME_BASE := 32.0
const NOTE_DROP := 25.0
const HEAP_DROP := 29.0
const HEAP_TALL := 8.0
const COUNT_WIDE := 74.0
const PICTURE := 74.0
const PICTURE_TALL := 58.0
const PICTURE_LEFT := 27.0
const MEDAL_RADIUS := 24.0
const RIGHT := 156.0
const BUTTON := Vector2(132.0, 46.0)
const BUTTON_PX := 19
const BUTTON_TRACKING := 1.0
const BOTTOM := 20.0
const RULE_ALPHA := 0.16
const DONE_ALPHA := 0.5
const TEXT := "受け取る"
const DONE := "受け取り済み"

var heading := ""
var note := ""
## 名前の行の右に出す、受け取れるもの(「50砂金」)。
var reward := ""
## 進み。`goal` が0なら出さない。
var now := 0
var goal := 0
## 左に立てる砂時計。
var card: CardData
## 左に置く、アイコンの丸い札(`card` があるときは出さない)。
var icon_id := ""
var done := false
var can_claim := true
## 右に「受け取る」の場所を空ける。
var has_side := true
var _unit := 1.0
var _rows := PackedStringArray()
var _button: SandGo


## 中身を入れ終えたら呼ぶ。
func lay(room: float, unit: float) -> ClaimRow:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_unit = unit
	var left := _left()
	_rows = SandText.paragraph(note, _px(NOTE_PX), room - left - _right())
	var tall := NAME_BASE + BOTTOM
	if goal > 0:
		tall += HEAP_DROP
	elif not note.is_empty():
		tall += NOTE_DROP * _rows.size()
	custom_minimum_size = Vector2(room, tall * unit)
	modulate.a = DONE_ALPHA if done else 1.0
	if can_claim and not done:
		_button = SandGo.new()
		_button.title = TEXT
		_button.title_px = _px(BUTTON_PX)
		_button.tracking = BUTTON_TRACKING
		_button.size = BUTTON * unit
		_button.position = Vector2(room, custom_minimum_size.y) - _button.size
		_button.position.y *= 0.5
		_button.pressed.connect(func() -> void: claimed.emit(_button.get_global_rect()))
		add_child(_button)
	return self


func hold_button() -> void:
	if _button != null:
		_button.disabled = true
		_button.queue_redraw()


func _px(base: int) -> int:
	return roundi(base * _unit)


func _right() -> float:
	return RIGHT * _unit if has_side else 0.0


func _left() -> float:
	return PICTURE * _unit if card != null or not icon_id.is_empty() else 0.0


func _draw() -> void:
	var palette := SandPalette.today()
	draw_rect(Rect2(0.0, 0.0, size.x, 1.0), Color(palette.text, RULE_ALPHA))
	var at := Vector2(_left(), NAME_BASE * _unit)
	var right := size.x - _right()
	var end := HORIZONTAL_ALIGNMENT_RIGHT
	SandText.line(self, heading, at, _px(NAME_PX), palette.text)
	SandText.line(self, reward, Vector2(right, at.y), _px(NAME_PX), palette.accent, end)
	if card != null:
		var foot := Vector2(PICTURE_LEFT * _unit, (size.y + PICTURE_TALL * _unit) * 0.5)
		SandMarks.likeness(self, foot, PICTURE_TALL * _unit, card)
	elif not icon_id.is_empty():
		ShopMedal.paint(
			self, icon_id, Vector2(PICTURE_LEFT * _unit, size.y * 0.5), MEDAL_RADIUS * _unit
		)
	if goal > 0:
		var ground := at + Vector2(0.0, HEAP_DROP * _unit)
		var broad := right - at.x - COUNT_WIDE * _unit
		SandMarks.heap(self, ground, broad, float(now) / goal, HEAP_TALL * _unit, palette)
		var count := Vector2(right, ground.y)
		SandText.line(self, "%d / %d" % [now, goal], count, _px(NOTE_PX), palette.soft, end)
	else:
		for row in _rows:
			at.y += NOTE_DROP * _unit
			SandText.line(self, row, at, _px(NOTE_PX), palette.soft)
	if done:
		var foot := Vector2(size.x, size.y * 0.5 + _px(NOTE_PX) * SandWindow.BASELINE)
		SandText.line(self, DONE, foot, _px(NOTE_PX), palette.text, end)
