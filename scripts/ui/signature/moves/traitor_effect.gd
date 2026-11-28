extends SignatureMove
## トレイターの設置(GameDesign.md 9章):駒の頭上に車輪の台に載った木馬が現れ、紅い操り糸を引きながら相手の駒へ弧を描いて転がっていく。
## 着くと糸が相手の駒に巻きついて締まり、相手の駒と自分の駒の両方に相手の色の小旗が立つ(反転。裏切ったのはどちらだったか)。

const APPEAR := 0.12
const ROLL := 0.34
const CINCH := 0.14
const RAISE := 0.14
## 木馬の出る位置(駒の中心から)、転がる弧の高さ、木馬の胴の半寸法と車輪の半径。
const START := Vector2(0.0, -70.0)
const ARC := 64.0
const BODY := Vector2(12.0, 5.5)
const WHEEL := 3.2
const TOP := 96.0


func top_extent() -> float:
	return TOP * zoom


func impact_at() -> float:
	return APPEAR + ROLL + CINCH + RAISE


func draw(item: CanvasItem, t: float) -> void:
	if targets.is_empty():
		return
	var alpha := fade_alpha(t) * minf(phase(t, 0.0, APPEAR) * 1.5, 1.0)
	var target := targets[0]
	var lingering := alpha * (1.0 - phase(t, impact_at(), FADE))
	var start := from + START * zoom
	var roll := ease(phase(t, APPEAR, ROLL), -1.6)
	var arrive := target + Vector2(0.0, -26.0) * zoom
	var horse := PourPaint.along(start, arrive, ARC, roll)
	TurncoatPaint.cord(item, from + Vector2(0.0, -16.0) * zoom, horse, ARC * 0.4, 1.0, lingering)
	var after := phase(t, APPEAR + ROLL, CINCH)
	TurncoatPaint.noose(item, target, after, lingering)
	_horse(
		item, horse, roll * ROLL * 40.0, signf(target.x - from.x + 0.001), lingering * (1.0 - after)
	)
	var raise := phase(t, APPEAR + ROLL + CINCH, RAISE)
	TurncoatPaint.plant(item, target, raise, lingering, t)
	TurncoatPaint.plant(item, from, raise, lingering, t, zoom)
	SignaturePaint.pulse_ring(item, target, phase(t, impact_at(), FADE), alpha)
	SignaturePaint.pulse_ring(item, from, phase(t, impact_at(), FADE), alpha)


## 車輪の台に載った板張りの木馬(進む向き `facing` へ頭を向ける)。`turn` は車輪の回り。
func _horse(item: CanvasItem, at: Vector2, turn: float, facing: float, alpha: float) -> void:
	if alpha <= 0.0:
		return
	var ci := item.get_canvas_item()
	var z := zoom
	var body := PackedVector2Array(
		[
			at + Vector2(-BODY.x, -BODY.y) * z,
			at + Vector2(BODY.x, -BODY.y) * z,
			at + Vector2(BODY.x, BODY.y) * z,
			at + Vector2(-BODY.x, BODY.y) * z
		]
	)
	var neck := PackedVector2Array(
		[
			at + Vector2(facing * 6.0, -BODY.y) * z,
			at + Vector2(facing * 12.0, -BODY.y - 11.0) * z,
			at + Vector2(facing * 19.0, -BODY.y - 8.0) * z,
			at + Vector2(facing * 12.0, -BODY.y + 1.0) * z,
		]
	)
	if facing < 0.0:
		neck.reverse()
	var cart := PackedVector2Array(
		[
			at + Vector2(-BODY.x - 3.0, BODY.y + 4.0) * z,
			at + Vector2(BODY.x + 3.0, BODY.y + 4.0) * z,
			at + Vector2(BODY.x + 3.0, BODY.y + 7.0) * z,
			at + Vector2(-BODY.x - 3.0, BODY.y + 7.0) * z
		]
	)
	for shape: PackedVector2Array in [cart, body, neck]:
		var mid := (shape[0] + shape[2]) * 0.5
		ShapePaint.convex_polygon(
			ci, ForesightPaint.grown(shape, mid, 1.8), Color(UiPalette.INK_950, alpha)
		)
		ShapePaint.convex_polygon(
			ci, shape, Color(UiPalette.OAK if shape != cart else UiPalette.EARTH, alpha)
		)
	for k in range(4):
		var x := (-BODY.x + 3.0 + float(k) * (BODY.x * 2.0 - 6.0) / 3.0) * z
		item.draw_line(
			at + Vector2(x, BODY.y * z),
			at + Vector2(x, (BODY.y + 4.0) * z),
			Color(UiPalette.EARTH, alpha),
			2.0 * z
		)
	for k in range(2):
		var c := (
			at + Vector2((-BODY.x + 4.0 + float(k) * (BODY.x * 2.0 - 8.0)) * z, (BODY.y + 8.0) * z)
		)
		ShapePaint.circle(ci, c, (WHEEL + 1.4) * z, Color(UiPalette.INK_950, alpha))
		ShapePaint.circle(ci, c, WHEEL * z, Color(UiPalette.EARTH, alpha))
		item.draw_line(
			c - Vector2.from_angle(turn) * WHEEL * z,
			c + Vector2.from_angle(turn) * WHEEL * z,
			Color(UiPalette.INK_950, alpha),
			1.0
		)
	ShapePaint.circle(
		ci, at + Vector2(facing * 15.0, -BODY.y - 8.0) * z, 1.2 * z, Color(UiPalette.INK_950, alpha)
	)
	item.draw_line(
		at + Vector2(-2.0, -2.0) * z,
		at + Vector2(-2.0, 3.0) * z,
		Color(UiPalette.EARTH, alpha),
		1.4 * z
	)
