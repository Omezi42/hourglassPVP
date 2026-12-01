extends SignatureMove
## ゴシップの設置(GameDesign.md 9章):駒の脇でレースの縁の桃色の扇がぱっと開き、扇の陰から囁きの小さな波が3つ
## 相手の側へ漂っていくと、その先で覗き窓が開いて青白く光り、静止の輪が広がる(「聞いた? あの人の手札」)。

const APPEAR := 0.1
const OPEN := 0.16
const WHISPER := 0.3
## 扇の要の位置(駒の中心から)と半径・開ききった角度・骨の数、囁きの波の数と大きさ・届く距離・出る間隔。
const PIVOT := Vector2(-30.0, -40.0)
const FAN_R := 30.0
const FAN_OPEN := 1.1
const RIBS := 7
const WAVES := 3
const WAVE_R := 9.0
const DISTANCE := 64.0
const WAVE_GAP := 0.08
const TOP := 100.0


func top_extent() -> float:
	return TOP * zoom


func impact_at() -> float:
	return APPEAR + OPEN + WHISPER


func draw(item: CanvasItem, t: float) -> void:
	if targets.is_empty():
		return
	var ci := item.get_canvas_item()
	var alpha := fade_alpha(t) * minf(phase(t, 0.0, APPEAR) * 1.5, 1.0)
	var up := PeekPaint.toward_foe(from, targets[0])
	var pivot := from + PIVOT * zoom
	_fan(item, pivot, ease(phase(t, APPEAR, OPEN), 0.4), alpha)
	var mouth := pivot + up * FAN_R * zoom
	var far := mouth + up * DISTANCE * zoom
	for i in range(WAVES):
		var s := phase(
			t, APPEAR + OPEN + WAVE_GAP * float(i), WHISPER - WAVE_GAP * float(WAVES - 1)
		)
		if s <= 0.0 or s >= 1.0:
			continue
		var at := mouth.lerp(far, s)
		var facing := up.angle()
		ShapePaint.arc(
			ci,
			at,
			WAVE_R * zoom * (0.6 + 0.6 * s),
			facing - 0.7,
			facing + 0.7,
			9,
			Color(UiPalette.FAN_PINK, alpha * (1.0 - s * 0.6)),
			2.4,
			true
		)
	var seen := phase(t, impact_at() - 0.08, 0.16)
	if seen > 0.0:
		PeekPaint.window(item, far, ease(seen, 0.5), alpha * minf(seen * 3.0, 1.0), zoom)
	SignaturePaint.pulse_ring(item, far, phase(t, impact_at(), FADE), alpha)


## 桃色の扇。要 `pivot` から上へ、`open`(0→1)だけ開く。
func _fan(item: CanvasItem, pivot: Vector2, open: float, alpha: float) -> void:
	if alpha <= 0.0 or open <= 0.0:
		return
	var ci := item.get_canvas_item()
	var radius := FAN_R * zoom
	var spread := FAN_OPEN * open + 0.08
	var leaf := PackedVector2Array([pivot])
	for i in range(RIBS * 2 + 1):
		var a := -PI * 0.5 - spread + 2.0 * spread * float(i) / float(RIBS * 2)
		leaf.append(pivot + Vector2.from_angle(a) * radius)
	ShapePaint.convex_polygon(
		ci, ForesightPaint.grown(leaf, pivot, 2.0), Color(UiPalette.INK_950, alpha)
	)
	ShapePaint.convex_polygon(ci, leaf, Color(UiPalette.FAN_PINK, alpha))
	var lace := PackedVector2Array()
	for i in range(1, leaf.size()):
		lace.append(leaf[i])
	ShapePaint.polyline(ci, lace, Color(UiPalette.IVORY, alpha), 3.0 * zoom, true)
	for i in range(RIBS + 1):
		var a := -PI * 0.5 - spread + 2.0 * spread * float(i) / float(RIBS)
		var rib := PackedVector2Array([pivot, pivot + Vector2.from_angle(a) * radius * 0.85])
		ShapePaint.polyline(ci, rib, Color(UiPalette.GOLD, alpha * 0.8), 1.4, true)
	ShapePaint.circle(ci, pivot, 3.0 * zoom, Color(UiPalette.GOLD, alpha))
