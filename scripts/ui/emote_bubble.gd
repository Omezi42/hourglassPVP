class_name EmoteBubble
extends Control
## 対局中に名札付近に出るエモートの吹き出し(GameDesign.md 9章、Architecture.md 6.6)。
## 表示後に自動でフェードアウトして消滅する。

const BUBBLE_PADDING := Vector2(16, 8)
const FADE_IN_DURATION := 0.3
const DISPLAY_DURATION := 3.0
const FADE_OUT_DURATION := 0.5
const FLOAT_OFFSET := 8.0
const FONT_SIZE := UiPalette.T_SMALL
const CORNER := 3.0
const SHADOW_SHIFT := Vector2(2.0, 4.0)

var text := ""
var is_opponent := false
var font_size := FONT_SIZE

var _font: Font = TextGlyphs.ui_font()
var _tween: Tween


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	measure()
	_start_animation()


## 吹き出しの大きさは文字が決める。**`_draw()` の中で `size` を書き換えない**
## (レイアウトが変わって再描画が呼ばれ、毎フレーム描き直し続けるため)。
func measure() -> void:
	if _font == null or text.is_empty():
		return
	custom_minimum_size = area_of(text, font_size)
	size = custom_minimum_size


func _start_animation() -> void:
	modulate.a = 0.0
	var original_y := position.y
	position.y = original_y + (FLOAT_OFFSET if is_opponent else -FLOAT_OFFSET)

	# **`set_parallel(true)` は「直前のtweenerと並行に走らせる」指定**であり、
	# 段を区切る手段にはならない。以前は待機のあとに `set_parallel(true)` を置いていたため、
	# **フェードアウトが待機と同時に始まり、実際には0.3秒しか見えていなかった**。
	# 段の区切りは `chain()`、並行は `parallel()` で1つずつ明示する。
	var target_y := original_y - (FLOAT_OFFSET if is_opponent else -FLOAT_OFFSET)
	_tween = create_tween()
	# フェードイン & スライド
	_tween.tween_property(self, "modulate:a", 1.0, FADE_IN_DURATION)
	_tween.parallel().tween_property(self, "position:y", original_y, FADE_IN_DURATION)
	# 待機(この間はっきり見えている)
	_tween.chain().tween_interval(DISPLAY_DURATION)
	# フェードアウト
	_tween.chain().tween_property(self, "modulate:a", 0.0, FADE_OUT_DURATION)
	_tween.parallel().tween_property(self, "position:y", target_y, FADE_OUT_DURATION)
	_tween.chain().tween_callback(queue_free)


func _draw() -> void:
	if not text.is_empty():
		paint(self, Rect2(Vector2.ZERO, size), text, font_size)


static func area_of(words: String, px: int) -> Vector2:
	var font := TextGlyphs.ui_font()
	return font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, px) + BUBBLE_PADDING * 2.0


## 吹き出しの面と文字。ショップの品の絵も、同じものを描く。
static func paint(canvas: CanvasItem, rect: Rect2, words: String, px: int) -> void:
	var palette := SandPalette.today()
	var ci := canvas.get_canvas_item()
	var cast := Rect2(rect.position + SHADOW_SHIFT, rect.size)
	UiKit.fill(ci, UiKit.rr(cast, CORNER), Color(palette.plate_low, 0.35))
	UiKit.vgrad(
		ci, UiKit.rr(rect, CORNER), [[0.0, palette.plate_hi], [1.0, palette.plate_low]], true
	)
	var rows := SandText.paragraph(words, px, rect.size.x - BUBBLE_PADDING.x)
	var step := px * SandSlab.NOTE_LEADING
	var at := (
		rect.get_center() + Vector2(0.0, px * SandSlab.BASELINE - step * (rows.size() - 1) * 0.5)
	)
	for row in rows:
		SandText.line(canvas, row, at, px, palette.text, HORIZONTAL_ALIGNMENT_CENTER)
		at.y += step
