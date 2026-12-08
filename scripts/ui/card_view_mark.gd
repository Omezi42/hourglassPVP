class_name CardViewMark
extends RefCounted
## 場の駒へ付ける2種の印の描画(GameDesign.md 9章「2段の対象選択」「奪った駒」)。
## 1段目で選んだ相手の駒の金の輪と「1」の札、奪った駒の台座の側面の塗りと「奪」の札。
## 状態(`pinned` / `seized_band`)は `CardView` に残し、ここは描画だけを持つ。

## 選んだ相手の駒の輪。台座の上面の外へ、縁取りの上に金を重ねる。
const PIN_RING_GROW := Vector2(5.0, 3.0)
const PIN_RING_OUTLINE := 7.0
const PIN_RING_WIDTH := 4.0
const PIN_RING_SEGMENTS := 40
## 「1」の札。駒の左上。
const PIN_TAG_AT := Vector2(16.0, 18.0)
const PIN_TAG_RADIUS := 13.0
## 「奪」の札。台座上面の中心から見て絵の右上。
const SEIZED_TAG_RADIUS := 16.0
const SEIZED_TAG_AT := Vector2(-4.0, -26.0)
const TAG_RIM := 2.0
const TAG_FACE_RATIO := 0.8
const TAG_FONT_RATIO := 1.25
const TAG_BASELINE := 0.36
## 奪った駒の台座。側面は色を暗くして塗り、上縁の手前の弧は明るく、下縁は暗く引く。
const SEIZED_SIDE_DARKEN := 0.3
const SEIZED_TOP_LIGHTEN := 0.3
const SEIZED_TOP_WIDTH := 3.0
const SEIZED_BOTTOM_DARKEN := 0.6
const SEIZED_BOTTOM_WIDTH := 2.0
const SEIZED_ARC_SEGMENTS := 32


## 選んだ相手の駒の輪。台座の層(`CardArtLayer`)の中で描く。
static func pin_ring(view: CardView, canvas: CanvasItem) -> void:
	var ci := canvas.get_canvas_item()
	var top := Vector2(view.size.x * 0.5, CardView.PEDESTAL_CENTER_Y)
	var radius := CardView.PEDESTAL_RADIUS + PIN_RING_GROW
	UiPaint.draw_ellipse_ring(
		ci, top, radius, UiPalette.BRASS_INK, PIN_RING_OUTLINE, PIN_RING_SEGMENTS
	)
	UiPaint.draw_ellipse_ring(ci, top, radius, UiPalette.GOLD_HI, PIN_RING_WIDTH, PIN_RING_SEGMENTS)


## 奪った駒の側面の塗り色。
static func seized_side_color(band: Color) -> Color:
	return band.darkened(SEIZED_SIDE_DARKEN)


## 奪った駒の台座の上縁(手前の弧)と下縁の線。上面を描いた後に重ねる。
static func seized_edges(
	ci: RID, top_center: Vector2, bottom_center: Vector2, radius: Vector2, band: Color
) -> void:
	ShapePaint.polyline(
		ci,
		_front_arc(top_center, radius),
		band.lightened(SEIZED_TOP_LIGHTEN),
		SEIZED_TOP_WIDTH,
		true
	)
	ShapePaint.polyline(
		ci,
		_front_arc(bottom_center, radius),
		band.darkened(SEIZED_BOTTOM_DARKEN),
		SEIZED_BOTTOM_WIDTH,
		true
	)


## 駒の手前へ描く札。選んだ相手の駒の「1」と、奪った駒の「奪」。
static func tags(view: CardView) -> void:
	if view.pinned:
		coin(view, PIN_TAG_AT, PIN_TAG_RADIUS, "1", UiPalette.GOLD, UiPalette.BRASS_INK)
	if view.seized_band.a > 0.0:
		var top := Vector2(view.size.x * 0.5, CardView.PEDESTAL_CENTER_Y)
		var at := (
			top + Vector2(CardView.PEDESTAL_RADIUS.x, -CardView.PEDESTAL_RADIUS.y) + SEIZED_TAG_AT
		)
		coin(view, at, SEIZED_TAG_RADIUS, "奪", view.seized_band, UiPalette.INK_950)


## 真鍮の縁の丸札。
static func coin(
	view: Control, center: Vector2, radius: float, text: String, face: Color, ink: Color
) -> void:
	var ci := view.get_canvas_item()
	ShapePaint.circle(ci, center, radius + TAG_RIM, UiPalette.BRASS_INK)
	ShapePaint.circle(ci, center, radius, UiPalette.BRASS)
	ShapePaint.circle(ci, center, radius * TAG_FACE_RATIO, face)
	var font := view.get_theme_default_font()
	var font_size := int(radius * TAG_FONT_RATIO)
	var width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	view.draw_string(
		font,
		center + Vector2(-width * 0.5, font_size * TAG_BASELINE),
		text,
		HORIZONTAL_ALIGNMENT_LEFT,
		-1,
		font_size,
		ink
	)


static func _front_arc(center: Vector2, radius: Vector2) -> PackedVector2Array:
	var points := PackedVector2Array()
	for i in range(SEIZED_ARC_SEGMENTS + 1):
		var angle := PI * float(i) / float(SEIZED_ARC_SEGMENTS)
		points.append(center + Vector2(cos(angle) * radius.x, sin(angle) * radius.y))
	return points
