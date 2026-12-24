class_name DemoFrame
extends Control
## 能力の実演(`CardEffectPreview`)を、夜の色の縁に収めて置く(GameDesign.md 9章「能力の実演」)。
## 図鑑の左下・実演の窓・語の窓で同じものを使う。

## 切り抜く盤面の縦横比(幅 / 高さ)。縦の画面では、対局と同じ縦の盤面で見せる。
const SHAPE := 1280.0 / 692.0
const PORTRAIT_SHAPE := 720.0 / 976.0
const LIP := 3.0
## 次の実演が始まるまで、前の実演の最後の1コマを薄く残す(選ぶたびに枠が真っ暗にならないように)。
const REST_ALPHA := 0.4
const FADE_OUT := 0.1
const FADE_IN := 0.2

var _preview: CardEffectPreview
var _tween: Tween


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## 幅 `wide` の枠の高さ。
static func tall(wide: float) -> float:
	return roundf(wide / (PORTRAIT_SHAPE if ScreenOrientation.is_portrait() else SHAPE))


func fit(wide: float) -> void:
	custom_minimum_size = Vector2(wide, tall(wide))
	size = custom_minimum_size
	if _preview != null:
		_preview.size = size
	queue_redraw()


## `delay` 秒置いてから始める。対局画面を作るのは重いので、画面の動きが済むのを待つ。
## 続けて別のカードを選んだときは、最後の1枚だけが始まる。
func show_card(card: CardData, kind := -1, delay := 0.0) -> void:
	stop()
	_tween = create_tween()
	if _preview != null:
		_tween.tween_property(_preview, "modulate:a", REST_ALPHA, FADE_OUT)
	_tween.tween_interval(delay)
	_tween.tween_callback(_start.bind(card, kind))


func stop() -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()
	if _preview != null:
		_preview.clear()


func _start(card: CardData, kind: int) -> void:
	if _preview == null:
		_preview = CardEffectPreview.new()
		_preview.custom_minimum_size = Vector2.ONE
		add_child(_preview)
	_preview.size = size
	_preview.modulate.a = REST_ALPHA
	_preview.show_card(card, kind)
	_tween = create_tween()
	_tween.tween_property(_preview, "modulate:a", 1.0, FADE_IN)


func _draw() -> void:
	var palette := SandPalette.today()
	draw_rect(Rect2(Vector2.ZERO, size).grow(LIP), palette.plate_low)
	draw_rect(Rect2(-LIP, -LIP, size.x + LIP * 2.0, 1.0), palette.plate_hi)
