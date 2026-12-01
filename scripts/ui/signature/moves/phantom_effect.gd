extends SignatureMove
## ファントムの設置(GameDesign.md 9章):駒の頭上に紅い帯の黒い山高帽が現れ、前に浮かんだ金縁の片眼鏡が相手の側を覗いて
## レンズが光ると、遠くで裏向きの札が1枚表に返って青白い写しとなり、弧を描いて自分の器へ飛ぶ(静止。一番欲しいものを選ぶのは見た者の特権だ)。

const APPEAR := 0.12
const GAZE := 0.2
const TURN := 0.12
const SEND := 0.26
## 帽子の位置(駒の中心から)と鍔・山の半分の大きさ、帯の高さ、片眼鏡の位置(帽子から)と半径、札が返る距離、器への弧の高さ。
const HAT := Vector2(-8.0, -78.0)
const BRIM := Vector2(20.0, 3.5)
const CROWN := Vector2(12.0, 14.0)
const BAND := 4.0
const MONOCLE := Vector2(20.0, 4.0)
const LENS := 7.0
const DISTANCE := 70.0
const ARC := 56.0
const TOP := 112.0


func top_extent() -> float:
	return TOP * zoom


func impact_at() -> float:
	return APPEAR + GAZE + TURN + SEND


func draw(item: CanvasItem, t: float) -> void:
	if targets.is_empty():
		return
	var ci := item.get_canvas_item()
	var alpha := fade_alpha(t) * minf(phase(t, 0.0, APPEAR) * 1.5, 1.0)
	var hat := from + HAT * zoom
	_hat(item, hat, alpha)
	var lens := hat + MONOCLE * zoom
	var far := lens + PeekPaint.toward_foe(from, targets[0]) * DISTANCE * zoom
	var gaze := phase(t, APPEAR, GAZE)
	var turn := phase(t, APPEAR + GAZE, TURN)
	var send := ease(phase(t, APPEAR + GAZE + TURN, SEND), 1.4)
	if gaze > 0.0 and send <= 0.0:
		PeekPaint.beam(item, lens, far, ease(gaze, 0.5), alpha * 0.8)
	if gaze >= 1.0 and send <= 0.0:
		PeekPaint.card(item, far, (1.0 - turn) * PI * 0.5, alpha, turn >= 0.5, zoom)
	elif send > 0.0 and t < impact_at():
		PeekPaint.card(
			item, PourPaint.along(far, targets[0], ARC, send), send * 0.6, alpha, true, zoom
		)
	ShapePaint.circle(ci, lens, LENS * zoom + 2.6, Color(UiPalette.INK_950, alpha))
	ShapePaint.circle(ci, lens, LENS * zoom + 1.4, Color(UiPalette.GOLD, alpha))
	ShapePaint.circle(
		ci, lens, LENS * zoom, Color(UiPalette.PEEK_LIGHT, alpha * (0.5 + 0.5 * sin(gaze * PI)))
	)
	ShapePaint.circle(
		ci, lens + Vector2(-2.0, -2.0) * zoom, 1.8 * zoom, Color(UiPalette.IVORY, alpha)
	)
	SignaturePaint.pulse_ring(item, targets[0], phase(t, impact_at(), FADE), alpha)


## 紅い帯の黒い山高帽。`at` は鍔の中心。
func _hat(item: CanvasItem, at: Vector2, alpha: float) -> void:
	if alpha <= 0.0:
		return
	var ci := item.get_canvas_item()
	var brim := MirrorPaint.ellipse(at, BRIM * zoom, 0.0, 16)
	var crown := PackedVector2Array(
		[
			at + Vector2(-CROWN.x, 0.0) * zoom,
			at + Vector2(-CROWN.x * 1.1, -CROWN.y * 2.0) * zoom,
			at + Vector2(CROWN.x * 1.1, -CROWN.y * 2.0) * zoom,
			at + Vector2(CROWN.x, 0.0) * zoom,
		]
	)
	_solid(ci, brim, at, alpha)
	_solid(ci, crown, at + Vector2(0.0, -CROWN.y) * zoom, alpha)
	var band := PackedVector2Array(
		[
			at + Vector2(-CROWN.x, -1.0) * zoom,
			at + Vector2(-CROWN.x * 1.02, -1.0 - BAND) * zoom,
			at + Vector2(CROWN.x * 1.02, -1.0 - BAND) * zoom,
			at + Vector2(CROWN.x, -1.0) * zoom,
		]
	)
	ShapePaint.convex_polygon(ci, band, Color(UiPalette.DUEL_CRIMSON, alpha))


func _solid(ci: RID, shape: PackedVector2Array, center: Vector2, alpha: float) -> void:
	ShapePaint.convex_polygon(
		ci, ForesightPaint.grown(shape, center, 2.0), Color(UiPalette.INK_950, alpha)
	)
	ShapePaint.convex_polygon(ci, shape, Color(UiPalette.SILK_HAT, alpha))
