class_name TodayName
extends SandTap
## 「今日のカード {名前}」(GameDesign.md 9章)。押すと図鑑のそのカードを開く。横は縦書き、縦は2行。

const LABEL := "今日のカード"
const TRACKING := 4.0
const NOTE_TRACKING := 2.0
const LINE_GAP := 6.0
const LINE_WIDTH := 1.5
const LINE_DROP := 9.0
const PRESS_SINK := 2.0
const REACH := Vector2(10.0, 10.0)

var _name := ""
var _layout: HomeLayout


func arrange(layout: HomeLayout) -> void:
	_layout = layout
	_fit()


## 空なら出さない(その日のカードを読めないあいだ)。
func show_name(card_name: String) -> void:
	_name = card_name
	visible = not card_name.is_empty()
	_fit()


func _fit() -> void:
	if _layout == null:
		return
	reach = REACH
	var px := _layout.card_font
	var note := _layout.card_note
	if _layout.portrait:
		position = _layout.card_at - Vector2(0.0, note)
		var width := maxf(SandText.width_of(_name, px), SandText.width_of(LABEL, note))
		size = Vector2(width, note + LINE_GAP + px)
	else:
		position = _layout.card_at - Vector2(px * 0.5, 0.0)
		var tall := (px + TRACKING) * _name.length()
		size = Vector2(px * 1.5 + note, maxf(tall, (note + NOTE_TRACKING) * LABEL.length()))
	queue_redraw()


func _draw() -> void:
	if _layout == null or _name.is_empty():
		return
	var palette := SandPalette.today()
	var px := _layout.card_font
	var note := _layout.card_note
	var bright := palette.text.lerp(palette.accent, _hover)
	var sink := Vector2(0.0, _press * PRESS_SINK)
	if _layout.portrait:
		SandText.line(self, LABEL, Vector2(0.0, note) + sink, note, palette.soft)
		var foot := Vector2(-1.0, size.y) + sink
		var width := SandText.line(self, _name, foot, px, bright)
		_line(Rect2(foot + Vector2(0.0, LINE_DROP), Vector2(width * _hover, LINE_WIDTH)))
		return
	var top := Vector2(px * 0.5, 0.0) + sink
	var tall := SandText.upright(self, _name, top, px, bright, TRACKING)
	SandText.upright(self, LABEL, top + Vector2(px, 1.0), note, palette.soft, NOTE_TRACKING)
	_line(Rect2(Vector2(-LINE_DROP + 2.0, 0.0) + sink, Vector2(LINE_WIDTH, tall * _hover)))


func _line(rect: Rect2) -> void:
	if _hover > 0.0:
		draw_rect(rect, SandPalette.today().accent)
