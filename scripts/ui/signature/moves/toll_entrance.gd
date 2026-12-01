extends SignatureMove
## トールの登場(GameDesign.md 9章):着地すると台座の左に立った紅白の遮断棒が、縦から横へがたんと倒れて台座の前を塞ぎ、
## 跳ね上がった金の硬貨がくるくる回りながら棒の付け根の箱へちゃりんと落ちる(通るなら一粒置いていけ)。

const SWING := 0.22
const COIN := 0.34
## 棒の付け根(台座の上面の中心から)と長さ・太さ、縞の数、行き過ぎて戻る量、硬貨の跳ね上がる高さと半径、箱の大きさ。
const PIVOT := Vector2(-44.0, -10.0)
const BOOM := 92.0
const BOOM_WIDTH := 7.0
const STRIPES := 6
const COIN_RISE := 52.0
const COIN_R := 6.0
const BOX := Vector2(11.0, 12.0)
const TOP := 100.0


func top_extent() -> float:
	return TOP * zoom


func impact_at() -> float:
	return CardUnitFx.LAND_DURATION


func duration() -> float:
	return impact_at() + SWING + COIN + FADE


func sound() -> int:
	return SoundBank.Sfx.SIG_TOLL


func draw(item: CanvasItem, t: float) -> void:
	if t < impact_at():
		return
	var ci := item.get_canvas_item()
	var alpha := fade_alpha(t) * minf(phase(t, impact_at(), 0.06) * 2.0, 1.0)
	var pivot := from + PIVOT * zoom
	var swing := back_out(phase(t, impact_at(), SWING))
	var angle := lerpf(-PI * 0.5, 0.0, swing)
	var dir := Vector2.from_angle(angle)
	var box := Rect2(pivot - BOX * zoom + Vector2(0.0, BOX.y * zoom), BOX * 2.0 * zoom)
	ShapePaint.convex_polygon(
		ci,
		UiPaint.rounded_rect_points_uniform(box.grow(1.6), 3.0, 3),
		Color(UiPalette.INK_950, alpha)
	)
	ShapePaint.convex_polygon(
		ci, UiPaint.rounded_rect_points_uniform(box, 2.4, 3), Color(UiPalette.CANVAS_GREEN, alpha)
	)
	for i in range(STRIPES):
		var a := pivot + dir * BOOM * zoom * float(i) / float(STRIPES)
		var b := pivot + dir * BOOM * zoom * float(i + 1) / float(STRIPES)
		var seg := PackedVector2Array([a, b])
		ShapePaint.polyline(
			ci, seg, Color(UiPalette.INK_950, alpha), (BOOM_WIDTH + 3.2) * zoom, false
		)
	for i in range(STRIPES):
		var a := pivot + dir * BOOM * zoom * float(i) / float(STRIPES)
		var b := pivot + dir * BOOM * zoom * float(i + 1) / float(STRIPES)
		var color := UiPalette.TOLL_RED if i % 2 == 0 else UiPalette.IVORY
		ShapePaint.polyline(
			ci, PackedVector2Array([a, b]), Color(color, alpha), BOOM_WIDTH * zoom, false
		)
	ShapePaint.circle(ci, pivot, 5.0 * zoom, Color(UiPalette.INK_950, alpha))
	ShapePaint.circle(ci, pivot, 3.6 * zoom, Color(UiPalette.SEAL_BRASS, alpha))
	var coin := phase(t, impact_at() + SWING * 0.6, COIN)
	if coin > 0.0 and coin < 1.0:
		var start := from + Vector2(BOOM * 0.4, -BOOM_WIDTH) * zoom
		var at := (
			start.lerp(box.get_center(), coin) - Vector2(0.0, COIN_RISE * zoom * sin(coin * PI))
		)
		var flip := absf(cos(coin * TAU * 2.0))
		var r := Vector2(COIN_R * maxf(flip, 0.2), COIN_R) * zoom
		MirrorPaint.blob(item, at, r, UiPalette.GOLD, alpha)
