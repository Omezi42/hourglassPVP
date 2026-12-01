extends SignatureMove
## デュエリストの効果(GameDesign.md 9章):相手の駒を砕くたび、駒の後ろに銀の三日月が昇り、細剣が胸の前から
## 真上へ振り上げられて礼をし、月明かりの中で砂粒が上へ戻っていく(恵与。勝った夜だけ砂が戻る)。

const RISE := 0.22
const SALUTE := 0.2
## 月の昇りきる位置(駒の中心から)・半径、剣の鍔の位置(駒の中心から)と長さ、振り上げる前の向き。
const MOON := Vector2(18.0, -64.0)
const MOON_R := 13.0
const GUARD := Vector2(-6.0, 6.0)
const LENGTH := 46.0
const REST := 2.4
const SEGMENTS := 16
const TOP := 90.0


func top_extent() -> float:
	return TOP * zoom


func impact_at() -> float:
	return RISE + SALUTE


func draw(item: CanvasItem, t: float) -> void:
	if targets.is_empty():
		return
	var alpha := fade_alpha(t) * minf(phase(t, 0.0, RISE) * 2.0, 1.0)
	var target := targets[0]
	var rise := ease(phase(t, 0.0, RISE), 0.5)
	_moon(item, target + MOON * zoom * rise, MOON_R * zoom, alpha)
	var salute := back_out(phase(t, RISE, SALUTE))
	var dir := Vector2.from_angle(lerpf(REST, -PI * 0.5, salute))
	DuelPaint.rapier(item, target + GUARD * zoom, dir, LENGTH * zoom, alpha, zoom)
	var after := phase(t, impact_at(), FADE)
	SignaturePaint.rising_grains(item, target, after, alpha)
	SignaturePaint.boon_ring(item, target, after, alpha)


## 右へ開いた銀の三日月(外の弧と、右へずらした内の弧で囲む)。
func _moon(item: CanvasItem, center: Vector2, r: float, alpha: float) -> void:
	if alpha <= 0.0:
		return
	var ci := item.get_canvas_item()
	ShapePaint.circle(ci, center, r * 1.9, Color(UiPalette.NIGHT_VEIL, alpha * 0.35))
	var points := PackedVector2Array()
	for i in range(SEGMENTS + 1):
		var a := lerpf(PI * 0.35, PI * 1.65, float(i) / float(SEGMENTS))
		points.append(center + Vector2(cos(a), sin(a)) * r)
	var inner := Vector2(r * 0.5, 0.0)
	var inner_r := r * 0.892
	for i in range(SEGMENTS + 1):
		var a := lerpf(PI * 1.48, PI * 0.52, float(i) / float(SEGMENTS))
		points.append(center + inner + Vector2(cos(a), sin(a)) * inner_r)
	var rim := PackedVector2Array(points)
	rim.append(points[0])
	ShapePaint.polyline(ci, rim, Color(UiPalette.INK_950, alpha), 3.0, true)
	ShapePaint.colored_polygon(ci, points, Color(UiPalette.STEEL, alpha))
