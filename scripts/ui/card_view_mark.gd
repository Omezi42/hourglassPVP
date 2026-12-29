class_name CardViewMark
extends RefCounted
## 場の駒の手前に重ねる印(GameDesign.md 9章)。1段目で選んだ「1」の札・奪った駒の小旗と「奪」の札・
## 封じの印・割れる前触れのひび・攻撃と反転の予測。状態は `CardView` に残し、ここは描画だけを持つ。

## 「1」の札と「奪」の札の中心。足元の中央から見た位置。
const PIN_TAG_AT := Vector2(-44.0, -118.0)
const PIN_TAG_RADIUS := 14.0
const SEIZED_TAG_AT := Vector2(45.0, -112.0)
const SEIZED_TAG_RADIUS := 16.0
const TAG_RIM := 2.0
const TAG_FONT := 1.2
## 小旗。右の足元に立てる。
const FLAG_AT := Vector2(35.0, -4.0)
const POLE_HEIGHT := 46.0
const POLE_WIDTH := 2.4
const FLAG_SIZE := Vector2(24.0, 16.0)
const FLAG_NOTCH := 7.0
const FLAG_SAG := 2.5


static func draw_over(view: CardView, canvas: CanvasItem) -> void:
	if view.mode != CardView.Mode.BOARD or not view.stands():
		return
	var foot := Vector2(view.size.x * 0.5, CardView.FOOT_Y)
	if view.crack_preview:
		CardViewPaint.crack(view, canvas)
	if view.lock_mark != CardSealEffects.Mark.NONE:
		var caged := view.lock_mark == CardSealEffects.Mark.CAGE
		SealMarkPaint.draw(canvas.get_canvas_item(), caged, foot)
	if view.seized_band.a > 0.0:
		_flag(canvas.get_canvas_item(), foot + FLAG_AT, view.seized_band)
		var ink := SandPalette.today().ink
		tag(canvas, foot + SEIZED_TAG_AT, SEIZED_TAG_RADIUS, "奪", view.seized_band, ink)
	if view.pinned and not view.pin_tag.is_empty():
		var palette := SandPalette.today()
		tag(canvas, foot + PIN_TAG_AT, PIN_TAG_RADIUS, view.pin_tag, palette.accent, palette.ink)
	if view.unit == null:
		return
	if view.flip_preview.is_empty():
		CardViewPaint.preview(view, canvas, view.stats.at(true))
	else:
		CardViewPaint.flip_preview(view, canvas)


## 夜の色で縁取った丸札。
static func tag(
	canvas: CanvasItem, center: Vector2, radius: float, text: String, face: Color, ink: Color
) -> void:
	var ci := canvas.get_canvas_item()
	ShapePaint.circle(ci, center, radius + TAG_RIM, SandPalette.today().plate_low)
	ShapePaint.circle(ci, center, radius, face)
	var font := TextGlyphs.ui_font()
	var px := int(radius * TAG_FONT)
	var width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	var at := center + Vector2(-width * 0.5, px * 0.36)
	canvas.draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, px, ink)


## 足元の砂に立てた小旗。色は元の持ち主の側。
static func _flag(ci: RID, at: Vector2, color: Color) -> void:
	var top := at - Vector2(0.0, POLE_HEIGHT)
	var dark := SandPalette.today().plate_low
	ShapePaint.polyline(ci, PackedVector2Array([at, top]), dark, POLE_WIDTH + 2.0, true)
	ShapePaint.polyline(
		ci, PackedVector2Array([at, top]), SandPalette.today().text, POLE_WIDTH - 1.0, true
	)
	var cloth := PackedVector2Array(
		[
			top,
			top + Vector2(FLAG_SIZE.x * 0.5, FLAG_SAG),
			top + Vector2(FLAG_SIZE.x, 0.0),
			top + Vector2(FLAG_SIZE.x - FLAG_NOTCH, FLAG_SIZE.y * 0.5),
			top + Vector2(FLAG_SIZE.x, FLAG_SIZE.y),
			top + Vector2(FLAG_SIZE.x * 0.5, FLAG_SIZE.y + FLAG_SAG),
			top + Vector2(0.0, FLAG_SIZE.y),
		]
	)
	UiKit.stroke(ci, cloth, dark, 3.0)
	UiKit.vgrad(ci, cloth, [[0.0, color.lightened(0.15)], [1.0, color.darkened(0.1)]])
