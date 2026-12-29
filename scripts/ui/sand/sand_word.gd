class_name SandWord
extends SandTap
## 字だけの入口(「アカウント」「ランキングを見る」「‹ 対戦する」)。面を持たず、乗ると字が明るくなり下線が伸びる。
## `position` は字の足元の線の上の点で、`align` に従って左・中央・右へ伸びる。

enum On {
	## 空・板の上(象牙色の字)。
	NIGHT,
	## 砂の上(夜の色の字)。
	SAND,
}

const LINE_DROP := 7.0
const LINE_WIDTH := 1.5
const LINE_ALPHA := 0.55
const REACH := Vector2(12.0, 14.0)
const PRESS_SINK := 2.0
const REST_ALPHA := 0.92
## 選んでいる語の下の線。
const CHOSEN_LINE := 3.5
const CHOSEN_DROP := 6.0
const QUIET_ALPHA := 0.72
## 押せないとき。下線も引かない。
const DISABLED_ALPHA := 0.4
const BACK_HALF := 0.32
const BACK_GAP := 0.65
const BASELINE := 0.36

var label := "":
	set(value):
		label = value
		_fit()
var on := On.NIGHT
var px := UiPalette.T_BODY
var align := HORIZONTAL_ALIGNMENT_LEFT
var underlined := true
## 並んだ語の1つ(`SandChoice`)。選ばれていないあいだは控えめな色にする。
var quiet := false
var chosen := false:
	set(value):
		if chosen != value:
			chosen = value
			queue_redraw()
## 取り返しのつきにくい操作(ログアウト)。赤い字にする。
var danger := false
## 画面の名前を兼ねた「戻る」。明朝にして、左に印を付ける。
var back := false
## 置いた点(字の足元の線の上)。
var _foot := Vector2.ZERO


static func make(text: String, surface: On, word_underlined := true) -> SandWord:
	var word := SandWord.new()
	word.on = surface
	word.underlined = word_underlined
	word.label = text
	return word


static func make_back(text: String) -> SandWord:
	var word := make(text, On.NIGHT, false)
	word.back = true
	word._fit()
	return word


func place(at: Vector2, font_px: int, to := HORIZONTAL_ALIGNMENT_LEFT, touch := REACH) -> void:
	_foot = at
	px = font_px
	align = to
	reach = touch
	_fit()


func _fit() -> void:
	var width := _text_left() + _text_width()
	size = Vector2(width, px)
	position = _foot - Vector2(0.0, px * (0.5 + BASELINE))
	if align == HORIZONTAL_ALIGNMENT_RIGHT:
		position.x -= width
	elif align == HORIZONTAL_ALIGNMENT_CENTER:
		position.x -= width * 0.5
	queue_redraw()


func _text_left() -> float:
	return px * BACK_GAP if back else 0.0


func _text_width() -> float:
	return SandText.title_width(label, px, 1.0) if back else SandText.width_of(label, px)


func _draw() -> void:
	var palette := SandPalette.today()
	var color := palette.ink if on == On.SAND else palette.text
	var line := palette.ink_soft if on == On.SAND else palette.accent
	if danger:
		color = SandPalette.danger_ink if on == On.SAND else SandPalette.danger
		line = color
	color.a = lerpf(REST_ALPHA, 1.0, _hover)
	if quiet and not chosen:
		color.a = lerpf(QUIET_ALPHA, 1.0, _hover)
	if disabled:
		color.a = DISABLED_ALPHA
	var at := Vector2(_text_left(), px * (0.5 + BASELINE) + _press * PRESS_SINK)
	if back:
		var mark := Vector2(px * BACK_HALF * 0.5 - _hover * PRESS_SINK, at.y - px * BASELINE)
		SandText.chevron(self, mark, px * BACK_HALF, color, -1.0)
		SandText.title(self, label, at, px, color, 1.0)
	else:
		SandText.line(self, label, at, px, color)
	if chosen:
		var tall := CHOSEN_LINE * px / UiPalette.T_BODY
		var mark := palette.ink if on == On.SAND else palette.accent
		draw_rect(Rect2(at.x, at.y + CHOSEN_DROP, _text_width(), tall), mark)
		return
	var drawn := 1.0 if underlined else _hover
	if disabled:
		drawn = 0.0
	if drawn > 0.0:
		var alpha := lerpf(LINE_ALPHA, 1.0, _hover)
		var bar := Rect2(at.x, at.y + LINE_DROP, _text_width() * drawn, LINE_WIDTH)
		draw_rect(bar, Color(line, alpha))
