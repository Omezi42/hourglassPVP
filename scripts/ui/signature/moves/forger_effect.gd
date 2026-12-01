extends SignatureMove
## フォージャーの常在(GameDesign.md 9章):相手が砂術を使うたび、駒の頭上に羊皮紙が広がり、白い羽根ペンが走って
## 紙の上に筆跡を写し取ると、紙が青白い写しの札に畳まれて自分の器へ飛ぶ(静止。筆跡まで同じなら本物と何が違う)。

const APPEAR := 0.1
const WRITE := 0.3
const FOLD := 0.1
const SEND := 0.22
## 羊皮紙の中心(駒の中心から)と半分の大きさ、筆跡の行数と波の数、羽根ペンの長さと幅、器への弧の高さ。
const SHEET := Vector2(0.0, -76.0)
const SHEET_HALF := Vector2(24.0, 16.0)
const LINES := 3
const WAVES := 5
const QUILL := 30.0
const VANE := 6.0
const ARC := 50.0
const TOP := 100.0


func top_extent() -> float:
	return TOP * zoom


func impact_at() -> float:
	return APPEAR + WRITE + FOLD + SEND


func draw(item: CanvasItem, t: float) -> void:
	if targets.is_empty():
		return
	var ci := item.get_canvas_item()
	var alpha := fade_alpha(t) * minf(phase(t, 0.0, APPEAR) * 1.5, 1.0)
	var sheet := from + SHEET * zoom
	var fold := ease(phase(t, APPEAR + WRITE, FOLD), 0.6)
	var send := ease(phase(t, APPEAR + WRITE + FOLD, SEND), 1.4)
	if fold < 1.0:
		var half := SHEET_HALF.lerp(PeekPaint.CARD, fold) * zoom
		var paper := PackedVector2Array(
			[
				sheet - half,
				sheet + Vector2(half.x, -half.y),
				sheet + half,
				sheet + Vector2(-half.x, half.y)
			]
		)
		ShapePaint.convex_polygon(
			ci, ForesightPaint.grown(paper, sheet, 2.0), Color(UiPalette.INK_950, alpha)
		)
		ShapePaint.convex_polygon(ci, paper, Color(UiPalette.PARCHMENT, alpha))
		var tip := _script(item, sheet, half, phase(t, APPEAR, WRITE), alpha * (1.0 - fold))
		_quill(item, tip, alpha * (1.0 - fold))
	elif t < impact_at():
		PeekPaint.card(
			item, PourPaint.along(sheet, targets[0], ARC, send), send * 0.6, alpha, true, zoom
		)
	SignaturePaint.pulse_ring(item, targets[0], phase(t, impact_at(), FADE), alpha)


## 紙の上の筆跡。`written`(0→1)まで行を左から書き、ペン先の位置を返す。
func _script(
	item: CanvasItem, center: Vector2, half: Vector2, written: float, alpha: float
) -> Vector2:
	var ci := item.get_canvas_item()
	var reach := written * float(LINES)
	var tip := center - half
	for row in range(LINES):
		var line := clampf(reach - float(row), 0.0, 1.0)
		if line <= 0.0:
			break
		var y := center.y - half.y * 0.5 + half.y * float(row) * 0.5
		var points := PackedVector2Array()
		for i in range(13):
			var u := line * float(i) / 12.0
			var x := center.x - half.x * 0.8 + half.x * 1.6 * u
			points.append(Vector2(x, y + sin(u * PI * float(WAVES)) * 2.2 * zoom))
		ShapePaint.polyline(ci, points, Color(UiPalette.NIGHT_VEIL, alpha), 1.6, true)
		tip = points[points.size() - 1]
	return tip


## 白い羽根ペン。ペン先 `tip` から右上へ反る。
func _quill(item: CanvasItem, tip: Vector2, alpha: float) -> void:
	if alpha <= 0.0:
		return
	var ci := item.get_canvas_item()
	var dir := Vector2(0.55, -1.0).normalized()
	var top := tip + dir * QUILL * zoom
	var side := dir.orthogonal() * VANE * zoom
	var vane := PackedVector2Array(
		[
			tip + dir * QUILL * 0.25 * zoom,
			top - side * 0.4 + dir * 4.0,
			top + side,
			tip + dir * QUILL * 0.4 * zoom + side * 0.5
		]
	)
	ShapePaint.convex_polygon(
		ci,
		ForesightPaint.grown(vane, (vane[0] + vane[2]) * 0.5, 1.6),
		Color(UiPalette.INK_950, alpha)
	)
	ShapePaint.convex_polygon(ci, vane, Color(UiPalette.IVORY, alpha))
	ShapePaint.polyline(
		ci, PackedVector2Array([tip, top]), Color(UiPalette.INK_950, alpha), 1.6, true
	)
