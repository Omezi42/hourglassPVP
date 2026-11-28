extends SignatureMove
## ルアーの設置(GameDesign.md 9章):駒の脇から竹の竿がしなって立ち、夕焼け色の疑似餌が釣り糸を引いて相手の駒へ弧を描いて飛ぶ。
## 鉤が掛かると輪が弾け、糸がぴんと張って紅い操り糸に変わり、相手の色の小旗が立つ(反転。ついていった砂は二度と振り向かない)。

const APPEAR := 0.12
const CAST := 0.3
const HOOK := 0.12
const REEL := 0.16
const RAISE := 0.14
## 竿の根元と先(駒の中心から)、投げる弧の高さ、疑似餌の大きさ。
const ROD_BASE := Vector2(-22.0, -26.0)
const ROD_TIP := Vector2(8.0, -104.0)
const ARC := 70.0
const LURE := Vector2(11.0, 6.0)
const TOP := 112.0


func top_extent() -> float:
	return TOP * zoom


func impact_at() -> float:
	return APPEAR + CAST + HOOK + REEL + RAISE


func draw(item: CanvasItem, t: float) -> void:
	if targets.is_empty():
		return
	var alpha := fade_alpha(t) * minf(phase(t, 0.0, APPEAR) * 1.5, 1.0)
	var target := targets[0]
	var lingering := alpha * (1.0 - phase(t, impact_at(), FADE))
	var cast := phase(t, APPEAR, CAST)
	var bend := sin(cast * PI) * 18.0 - phase(t, APPEAR + CAST + HOOK, REEL) * 10.0
	var base := from + ROD_BASE * zoom
	var tip := from + (ROD_TIP + Vector2(bend, 0.0)) * zoom
	_rod(item, base, tip, lingering)
	var hooked := APPEAR + CAST
	var reel := phase(t, hooked + HOOK, REEL)
	var lure_at := PourPaint.along(tip, target + Vector2(0.0, -14.0) * zoom, ARC, ease(cast, 0.7))
	if cast < 1.0:
		_line(item, tip, lure_at, ARC * 0.3, lingering)
	else:
		_line(item, tip, lure_at, ARC * 0.3 * (1.0 - reel), lingering * (1.0 - reel))
		TurncoatPaint.cord(item, tip, target, ARC * 0.3 * (1.0 - reel), reel, lingering)
	if cast > 0.0:
		var turn := (target - tip).angle() * (1.0 - cast) + PI * 0.1
		_lure(item, lure_at, turn, lingering * (1.0 - reel))
	SignaturePaint.pulse_ring(
		item, target + Vector2(0.0, -14.0) * zoom, phase(t, hooked, HOOK * 2.0), lingering
	)
	TurncoatPaint.plant(item, target, phase(t, hooked + HOOK + REEL, RAISE), lingering, t)
	SignaturePaint.pulse_ring(item, target, phase(t, impact_at(), FADE), alpha)


## 節を刻んだ竹の竿
func _rod(item: CanvasItem, base: Vector2, tip: Vector2, alpha: float) -> void:
	if alpha <= 0.0:
		return
	var ci := item.get_canvas_item()
	var rod := PackedVector2Array()
	for i in range(9):
		var u := float(i) / 8.0
		rod.append(base.lerp(tip, u) + Vector2(-8.0 * sin(u * PI) * zoom, 0.0))
	ShapePaint.polyline(ci, rod, Color(UiPalette.INK_950, alpha), 6.2 * zoom, true)
	ShapePaint.polyline(ci, rod, Color(UiPalette.BAMBOO, alpha), 4.0 * zoom, true)
	for i in range(1, 8, 2):
		ShapePaint.circle(ci, rod[i], 2.6 * zoom, Color(UiPalette.OLIVE_OIL, alpha))


func _line(item: CanvasItem, a: Vector2, b: Vector2, sag: float, alpha: float) -> void:
	if alpha <= 0.0:
		return
	var points := PackedVector2Array()
	for i in range(13):
		points.append(PourPaint.along(a, b, -sag, float(i) / 12.0))
	ShapePaint.polyline(
		item.get_canvas_item(), points, Color(UiPalette.IVORY, alpha * 0.85), 1.2, true
	)


## 夕焼け色の太った疑似餌(背の斑・目・透けた舌)
func _lure(item: CanvasItem, at: Vector2, turn: float, alpha: float) -> void:
	if alpha <= 0.0:
		return
	var ci := item.get_canvas_item()
	var axis := Vector2.from_angle(turn)
	var side := Vector2(-axis.y, axis.x)
	var body := PackedVector2Array()
	for i in range(17):
		var a := TAU * float(i) / 16.0
		var taper := 1.0 - 0.35 * maxf(cos(a), 0.0)
		body.append(at + axis * cos(a) * LURE.x * zoom + side * sin(a) * LURE.y * zoom * taper)
	var lip := PackedVector2Array(
		[
			at - axis * LURE.x * zoom,
			at - axis * (LURE.x + 7.0) * zoom + side * 5.0 * zoom,
			at - axis * (LURE.x - 2.0) * zoom + side * 3.0 * zoom
		]
	)
	ShapePaint.convex_polygon(ci, lip, Color(UiPalette.CRYSTAL, alpha * 0.8))
	ShapePaint.convex_polygon(
		ci, ForesightPaint.grown(body, at, 2.0), Color(UiPalette.INK_950, alpha)
	)
	ShapePaint.convex_polygon(ci, body, Color(UiPalette.EMBER, alpha))
	ShapePaint.circle(
		ci, at + side * 2.0 * zoom, LURE.y * 0.5 * zoom, Color(UiPalette.SAND_HI, alpha)
	)
	for k in range(3):
		ShapePaint.circle(
			ci,
			at + axis * (2.0 + 3.0 * float(k)) * zoom - side * 2.5 * zoom,
			1.1 * zoom,
			Color(UiPalette.INK_950, alpha)
		)
	var eye := at - axis * LURE.x * 0.55 * zoom - side * 1.0 * zoom
	ShapePaint.circle(ci, eye, 2.4 * zoom, Color(UiPalette.SAND_HI, alpha))
	ShapePaint.circle(ci, eye, 1.2 * zoom, Color(UiPalette.INK_950, alpha))
