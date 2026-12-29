class_name CardMatchTurnFeed
extends Control
## 相手の1手の実況(GameDesign.md 9章)。相手(CPU・オンライン)の手は短い間隔で続けて適用されるため、
## 何をされたのかを起きた場所の近くへ短く出す。
##
## **文言は `CardMatchLog` が積んだ行をそのまま使う**(`recorded` を購読する)。
## 自前で組み立てると、読み返したログと画面に出た文が食い違うため。
##
## 盤面の駒より手前へ出す必要があるが、`Control._draw()` は自分の子より背面に描かれる。
## `CardMatchStatus` と同じく独立したオーバーレイのノードとして持つ。

const CAPTION_DURATION := 1.5
const CAPTION_FONT_SIZE := 17
const CAPTION_RISE := 14.0
const CAPTION_PAD := Vector2(16.0, 9.0)
const CAPTION_ALPHA := 0.92
## 実況を出す高さ。駒に重ねると、何が起きた駒なのかが隠れる。
const CAPTION_GAP := 44.0
const EDGE := 8.0
## 実況に出す種別。ダメージ(hp)は体力の溝の演出が示すため重ねない。
const NARRATED := ["play", "cast", "flip", "attack", "time_up"]

var _screen: Control
var _font: Font
var _caption_text := ""
var _caption_at := Vector2.ZERO
var _caption_left := 0.0
## 実況の文字の大きさ。縦では大きくする(`apply_layout()`)。
var _caption_font_size := CAPTION_FONT_SIZE


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_font = TextGlyphs.ui_font()
	set_process(false)


## 向きに合わせる(`CardMatchArrange`)。
func apply_layout(layout: CardMatchLayout) -> void:
	size = layout.screen_size
	_caption_font_size = roundi(CAPTION_FONT_SIZE * layout.text_scale)
	queue_redraw()


## 相手の1手を実況する。`at` は起きた場所(画面の座標)。
func say(text: String, at: Vector2) -> void:
	_caption_text = text
	_caption_at = at
	_caption_left = CAPTION_DURATION
	set_process(true)
	queue_redraw()


func clear() -> void:
	_caption_left = 0.0
	set_process(false)
	queue_redraw()


func _process(delta: float) -> void:
	_caption_left = maxf(_caption_left - delta, 0.0)
	if _caption_left <= 0.0:
		set_process(false)
	queue_redraw()


## 起きた場所の近くへ、少し浮かせながら出す。
func _draw() -> void:
	if _caption_left <= 0.0:
		return
	var ratio := _caption_left / CAPTION_DURATION
	var alpha: float = minf(ratio * 5.0, 1.0)
	var font_size := _caption_font_size
	var width := _font.get_string_size(_caption_text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	# 相手の駒の上は器と体力の溝、自分の駒の下は手札なので、どちらも手番の板の側へ逃がす。
	var below := _caption_at.y < CardMatchLayout.current().rail_y()
	var offset := CAPTION_GAP + (1.0 - ratio) * CAPTION_RISE
	var at := Vector2(_caption_at.x - width * 0.5, _caption_at.y + (offset if below else -offset))
	at.x = clampf(at.x, CAPTION_PAD.x + EDGE, size.x - width - CAPTION_PAD.x - EDGE)
	at.y = clampf(at.y, font_size + CAPTION_PAD.y + EDGE, size.y - CAPTION_PAD.y - EDGE)
	var plate := Rect2(
		at - Vector2(CAPTION_PAD.x, font_size * 0.86 + CAPTION_PAD.y),
		Vector2(width, font_size) + CAPTION_PAD * 2.0
	)
	var palette := SandPalette.today()
	var face := UiKit.rr(plate, SandSlab.CORNER)
	# 板は文字より速く消す(同じ速さで消すと、文字が薄れた後も暗い板だけが空の枠のように残る)。
	UiKit.fill(get_canvas_item(), face, Color(palette.plate_low, alpha * alpha * CAPTION_ALPHA))
	var color := Color(palette.text, alpha)
	draw_string(_font, at, _caption_text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)


## 対局ログを購読して、**相手の手だけ**を同じ文言で実況する(GameDesign.md 9章)。
## 自分の手は自分で指しているので出さない。配線をここへ置くことで、
## 対局画面は生成して `watch()` を呼ぶだけで済む。
func watch(screen: Control, log: CardMatchLog) -> void:
	_screen = screen
	if not log.recorded.is_connected(_on_recorded):
		log.recorded.connect(_on_recorded)


func _on_recorded(line: String, kind: String, side: int, slot: int) -> void:
	if _screen == null or side < 0 or side == _screen.my_side:
		return
	if not _screen.is_interactive() or not NARRATED.has(kind):
		return
	# 誘導対局では、すなえるが相手の手を先に言う(GameDesign.md 18章)。
	if _screen._tutorial.ran_this_match:
		return
	say(line, _screen._geometry.slot_center(side, slot))
