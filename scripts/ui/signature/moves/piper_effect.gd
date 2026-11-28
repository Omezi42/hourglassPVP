extends SignatureMove
## パイパーの設置(GameDesign.md 9章):駒の頭上に金の輪を嵌めた長い木の笛が斜めに浮かび、笛の口から金の音符が近い駒から順に
## 連れ去る駒それぞれへ弧を描いて飛ぶ。届いた音符は紅い操り糸になって笛と駒を結び、駒に相手の色の小旗が立つ(反転)。
## 笛の音についていくのは年寄りばかりだった。

const APPEAR := 0.14
const FLIGHT := 0.28
const RAISE := 0.14
## 駒ごとの遅れ(駒が多いときは全体が `SPAN` に収まるよう縮める)。
const LAG := 0.1
const SPAN := 0.3
## 笛の中心(駒の中心から)・半分の長さ・太さ・傾き、音符の飛ぶ弧の高さと大きさ。
const PIPE := Vector2(-4.0, -92.0)
const PIPE_HALF := 30.0
const PIPE_W := 5.0
const PIPE_TILT := -0.28
const ARC := 48.0
const NOTE := 6.0
const TOP := 114.0


func top_extent() -> float:
	return TOP * zoom


func impact_at() -> float:
	return APPEAR + FLIGHT + RAISE + _lag() * float(maxi(targets.size() - 1, 0))


func reaches(index: int, t: float) -> bool:
	return t >= APPEAR + FLIGHT + RAISE + _lag() * float(_order().find(index))


func sound() -> int:
	return SoundBank.Sfx.SIG_PIPER


func draw(item: CanvasItem, t: float) -> void:
	if targets.is_empty():
		return
	var alpha := fade_alpha(t) * minf(phase(t, 0.0, APPEAR) * 1.5, 1.0)
	var lingering := alpha * (1.0 - phase(t, impact_at(), FADE))
	var center := from + PIPE * zoom
	var axis := Vector2.from_angle(PIPE_TILT)
	var bell := center + axis * PIPE_HALF * zoom
	var order := _order()
	for rank in range(order.size()):
		var i: int = order[rank]
		var start := APPEAR + _lag() * float(rank)
		var target := targets[i]
		var flight := phase(t, start, FLIGHT)
		var landed := flight >= 1.0
		if landed:
			TurncoatPaint.cord(item, bell, target, ARC * 0.5, 1.0, lingering)
		elif flight > 0.0:
			TurncoatPaint.cord(item, bell, target, ARC * 0.5, ease(flight, 0.8), lingering * 0.8)
			_note(item, PourPaint.along(bell, target, ARC, ease(flight, 0.8)), lingering)
		TurncoatPaint.plant(item, target, phase(t, start + FLIGHT, RAISE), lingering, t)
		SignaturePaint.pulse_ring(item, target, phase(t, start + FLIGHT + RAISE, FADE), alpha)
	_pipe(item, center, axis, alpha)


## 金の輪を嵌めた長い木の笛と指穴、開いた口。
func _pipe(item: CanvasItem, center: Vector2, axis: Vector2, alpha: float) -> void:
	if alpha <= 0.0:
		return
	var ci := item.get_canvas_item()
	var half := axis * PIPE_HALF * zoom
	var body := PackedVector2Array([center - half, center + half])
	ShapePaint.polyline(ci, body, Color(UiPalette.INK_950, alpha), (PIPE_W + 2.8) * zoom, true)
	ShapePaint.polyline(ci, body, Color(UiPalette.EARTH, alpha), PIPE_W * zoom, true)
	var side := Vector2(-axis.y, axis.x)
	var mouth := center + half
	var flare := PackedVector2Array(
		[
			mouth - axis * 4.0 * zoom + side * 2.6 * zoom,
			mouth + axis * 3.0 * zoom + side * 6.0 * zoom,
			mouth + axis * 3.0 * zoom - side * 6.0 * zoom,
			mouth - axis * 4.0 * zoom - side * 2.6 * zoom
		]
	)
	ShapePaint.convex_polygon(
		ci, ForesightPaint.grown(flare, mouth, 1.8), Color(UiPalette.INK_950, alpha)
	)
	ShapePaint.convex_polygon(ci, flare, Color(UiPalette.KINTSUGI, alpha))
	for u: float in [-0.6, 0.25]:
		var ring := PackedVector2Array(
			[center + half * u - side * 3.4 * zoom, center + half * u + side * 3.4 * zoom]
		)
		ShapePaint.polyline(ci, ring, Color(UiPalette.KINTSUGI, alpha), 2.4 * zoom, true)
	for k in range(4):
		ShapePaint.circle(
			ci,
			center + half * (-0.35 + 0.17 * float(k)) - side * 0.6 * zoom,
			1.2 * zoom,
			Color(UiPalette.INK_950, alpha)
		)


## 金の八分音符(玉・符尾・旗)
func _note(item: CanvasItem, at: Vector2, alpha: float) -> void:
	if alpha <= 0.0:
		return
	var ci := item.get_canvas_item()
	var stem_top := at + Vector2(NOTE * 0.8, -NOTE * 2.6)
	ShapePaint.circle(ci, at, NOTE + 1.6, Color(UiPalette.INK_950, alpha))
	item.draw_line(at + Vector2(NOTE * 0.8, 0.0), stem_top, Color(UiPalette.INK_950, alpha), 3.4)
	ShapePaint.circle(ci, at, NOTE, Color(UiPalette.KINTSUGI, alpha))
	item.draw_line(at + Vector2(NOTE * 0.8, 0.0), stem_top, Color(UiPalette.KINTSUGI, alpha), 1.8)
	var flag := PackedVector2Array(
		[
			stem_top,
			stem_top + Vector2(NOTE * 0.9, NOTE * 0.8),
			stem_top + Vector2(NOTE * 0.4, NOTE * 1.6)
		]
	)
	ShapePaint.polyline(ci, flag, Color(UiPalette.KINTSUGI, alpha), 2.0, true)


## 近い駒から順に連れ去る並び(出どころからの距離の近い順)。
func _order() -> Array[int]:
	var order: Array[int] = []
	for i in range(targets.size()):
		order.append(i)
	order.sort_custom(
		func(a: int, b: int) -> bool:
			return from.distance_to(targets[a]) < from.distance_to(targets[b])
	)
	return order


func _lag() -> float:
	return minf(LAG, SPAN / float(maxi(targets.size() - 1, 1)))
