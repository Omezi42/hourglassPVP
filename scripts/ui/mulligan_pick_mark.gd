class_name MulliganPickMark
extends Control
## マリガンで引き直すと選んだ札へ重ねる「砂時計を裏返した印」(GameDesign.md 9章)。
## 札(`CardView`)の子として足す。**`Control._draw()` は子より背面に描かれる**ため、
## 札の `_draw()` ではなく独立したノードで札の絵の上へ重ねる。

const ICON := preload("res://assets/ui/icons/redraw.png")
const RADIUS := 30.0
const WORD := "戻す"
const WORD_FONT := 17
## 語の板。円の下の縁へ重ねて留める。
const PLATE := Vector2(54.0, 26.0)
const PLATE_OVERLAP := 8.0
const PLATE_CORNER := 3.0
const ICON_SIDE := 36.0
const RIM := 1.5
## 付くとき: 大きめから収まり、不透明になりながら、やり直しの矢印が回って止まる。
const POP_SCALE := 1.25
const POP_DURATION := 0.16
const POP_FADE_DURATION := 0.08
const POP_START_ROTATION := -PI * 0.5
## 外すとき: 縮み、薄れ、逆へ少し回って消える。
const HIDE_SCALE := 0.6
const HIDE_DURATION := 0.12
const HIDE_ROTATION := -PI / 3.0

var _tween: Tween
var _shown := false


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size = Vector2(RADIUS * 2.0, RADIUS * 2.0 + PLATE.y - PLATE_OVERLAP)
	pivot_offset = Vector2(RADIUS, RADIUS)
	visible = false


## 印を出す / 消す。途中で反対の操作が来ても、今の値から続ける。
func set_shown(shown: bool) -> void:
	if shown == _shown:
		return
	_shown = shown
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_tween = create_tween()
	_tween.set_parallel(true)
	if shown:
		if not visible:
			visible = true
			scale = Vector2.ONE * POP_SCALE
			modulate.a = 0.0
			rotation = POP_START_ROTATION
		(
			_tween
			. tween_property(self, "scale", Vector2.ONE, POP_DURATION)
			. set_trans(Tween.TRANS_BACK)
			. set_ease(Tween.EASE_OUT)
		)
		_tween.tween_property(self, "modulate:a", 1.0, POP_FADE_DURATION)
		(
			_tween
			. tween_property(self, "rotation", 0.0, POP_DURATION)
			. set_trans(Tween.TRANS_CUBIC)
			. set_ease(Tween.EASE_OUT)
		)
		return
	(
		_tween
		. tween_property(self, "scale", Vector2.ONE * HIDE_SCALE, HIDE_DURATION)
		. set_trans(Tween.TRANS_CUBIC)
		. set_ease(Tween.EASE_IN)
	)
	(
		_tween
		. tween_property(self, "modulate:a", 0.0, HIDE_DURATION)
		. set_trans(Tween.TRANS_CUBIC)
		. set_ease(Tween.EASE_IN)
	)
	(
		_tween
		. tween_property(self, "rotation", HIDE_ROTATION, HIDE_DURATION)
		. set_trans(Tween.TRANS_CUBIC)
		. set_ease(Tween.EASE_IN)
	)
	_tween.chain().tween_callback(_hide_done)


func _hide_done() -> void:
	visible = false


func _draw() -> void:
	var ci := get_canvas_item()
	var center := pivot_offset
	var palette := SandPalette.today()
	UiKit.fill(ci, UiKit.ellipse(center, Vector2.ONE * RADIUS), palette.accent)
	UiKit.fill(ci, UiKit.ellipse(center, Vector2.ONE * (RADIUS - RIM)), palette.plate_low)
	var icon_rect := Rect2(
		center - Vector2(ICON_SIDE, ICON_SIDE) * 0.5, Vector2(ICON_SIDE, ICON_SIDE)
	)
	draw_texture_rect(ICON, icon_rect, false, palette.accent)
	_draw_word(ci, palette)


func _draw_word(ci: RID, palette: SandPalette) -> void:
	var plate := Rect2(pivot_offset + Vector2(-PLATE.x * 0.5, RADIUS - PLATE_OVERLAP), PLATE)
	UiKit.fill(ci, UiKit.rr(plate, PLATE_CORNER), palette.accent)
	UiKit.fill(ci, UiKit.rr(plate.grow(-RIM), PLATE_CORNER - RIM * 0.5), palette.plate_low)
	var font := TextGlyphs.ui_font()
	var width := font.get_string_size(WORD, HORIZONTAL_ALIGNMENT_LEFT, -1, WORD_FONT).x
	var at := plate.get_center() + Vector2(-width * 0.5, WORD_FONT * SandSlab.BASELINE)
	draw_string(font, at, WORD, HORIZONTAL_ALIGNMENT_LEFT, -1, WORD_FONT, palette.text)
