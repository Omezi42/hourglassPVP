class_name TutorialBand
extends Control
## 誘導対局のすなえるの帯(GameDesign.md 18章)。立ち絵・2行の文・「つぎへ」・どこまで勝ったかの点。
## 自分の情報帯の場所に置き、卓も駒も覆わない。何を言うか・いつ進めるかは `CardMatchTutorial` が決める。

signal next_pressed

const FRAME := 4.0
const CORNER := 10.0
const INSET := FRAME + 4.0
## すなえるは帯の底に立たせ、頭を帯の上へはみ出させる。帯の高さに収めると話し手として目に入らない。
const PORTRAIT_SIZE := Vector2(72, 96)
const TEXT_GAP := 8.0
const FONT_SIZE := 20
## 縦は帯ごと拡大するため、文の幅に合わせて小さくする。
const FONT_SIZE_PORTRAIT := 18
const NEXT_SIZE := Vector2(88, 36)
const NEXT_GAP := 6.0
const DOT_RADIUS := 5.0
const DOT_STEP := 17.0
const DOT_SEGMENTS := 20
const DOT_RIM_WIDTH := 1.5
const DOT_EMPTY_ALPHA := 0.2
const DOT_RIM_ALPHA := 0.7
const PANEL_STYLE := "res://resources/theme/content_panel.tres"

## 盤面の数と、勝った数。
var board_count := 0
var won_count := 0:
	set(value):
		won_count = value
		_dots.queue_redraw()

var _panel: Panel
var _text: RichTextLabel
var _next: Button
var _dots: Control
var _sunaeru: SunaeruPortrait
var _plain := ""


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel = Panel.new()
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var base: StyleBox = load(PANEL_STYLE)
	if base is CodedPanelStyle:
		var style := base.duplicate() as CodedPanelStyle
		style.frame_thickness = FRAME
		style.corner_radius = CORNER
		_panel.add_theme_stylebox_override("panel", style)
	add_child(_panel)

	_text = RichTextLabel.new()
	_text.bbcode_enabled = true
	_text.scroll_active = false
	_text.autowrap_mode = TextServer.AUTOWRAP_OFF
	_text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_text.add_theme_color_override("default_color", UiPalette.IVORY)
	add_child(_text)

	_next = CodedButton.make("つぎへ", NEXT_SIZE)
	_next.visible = false
	_next.pressed.connect(func() -> void: next_pressed.emit())
	add_child(_next)

	_dots = Control.new()
	_dots.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dots.draw.connect(_draw_dots)
	add_child(_dots)

	_sunaeru = SunaeruPortrait.new()
	_sunaeru.size = PORTRAIT_SIZE
	add_child(_sunaeru)


## 向きに合わせて置く。文字の大きさ「大」では横の帯だけを上へ伸ばす(縦は既に大きい)。
func apply_layout(layout: CardMatchLayout) -> void:
	var grow := 1.0 if layout.portrait else TextSize.factor()
	var font_size := FONT_SIZE_PORTRAIT if layout.portrait else roundi(FONT_SIZE * grow)
	size = Vector2(layout.tutorial_band_size.x, layout.tutorial_band_size.y * grow)
	scale = Vector2.ONE * layout.tutorial_scale
	position = layout.tutorial_band_position
	position.y -= (size.y - layout.tutorial_band_size.y) * scale.y
	_panel.size = size
	_text.add_theme_font_size_override("normal_font_size", font_size)
	var text_left := INSET + PORTRAIT_SIZE.x + TEXT_GAP
	_text.position = Vector2(text_left, 0.0)
	_text.size = Vector2(size.x - text_left - INSET, size.y)
	_sunaeru.position = Vector2(INSET, size.y - FRAME - PORTRAIT_SIZE.y)
	_arrange_right()


## 右の列。上に点、その下に「つぎへ」。ボタンは一度広がると自分では縮まないため、毎回大きさを戻す。
func _arrange_right() -> void:
	_next.custom_minimum_size = NEXT_SIZE
	_next.size = NEXT_SIZE
	var dots_height := DOT_RADIUS * 2.0
	var top := (size.y - dots_height - NEXT_GAP - NEXT_SIZE.y) * 0.5
	_dots.size = Vector2(NEXT_SIZE.x, dots_height)
	_dots.position = Vector2(size.x - INSET - NEXT_SIZE.x, top)
	_next.position = Vector2(_dots.position.x, top + dots_height + NEXT_GAP)
	_dots.queue_redraw()


## `[ ]` で囲んだ語を琥珀にして出す。
func say(text: String, with_next: bool) -> void:
	_plain = text.replace("[", "").replace("]", "")
	var open := "[color=#%s]" % UiPalette.SAND_HI.to_html(false)
	# 置き換えたタグの括弧をもう一度置き換えないよう、閉じ括弧を先に別の字へ逃がす。
	_text.text = text.replace("]", "\n\n").replace("[", open).replace("\n\n", "[/color]")
	_next.visible = with_next
	_arrange_right()


func plain_text() -> String:
	return _plain


## すなえるの頭が帯の上へはみ出す高さ(画面の座標)。
func head_overhang() -> float:
	return maxf(-_sunaeru.position.y, 0.0) * scale.y


func cheer() -> void:
	_sunaeru.cheer()


func _draw_dots() -> void:
	var ci := _dots.get_canvas_item()
	var left := (_dots.size.x - DOT_STEP * (board_count - 1)) * 0.5
	for i in board_count:
		var at := Vector2(left + DOT_STEP * i, _dots.size.y * 0.5)
		if i < won_count:
			ShapePaint.circle(ci, at, DOT_RADIUS, UiPalette.SAND_HI)
			continue
		ShapePaint.circle(ci, at, DOT_RADIUS, Color(UiPalette.SAND, DOT_EMPTY_ALPHA))
		ShapePaint.arc(
			ci,
			at,
			DOT_RADIUS,
			0.0,
			TAU,
			DOT_SEGMENTS,
			Color(UiPalette.SAND, DOT_RIM_ALPHA),
			DOT_RIM_WIDTH
		)
