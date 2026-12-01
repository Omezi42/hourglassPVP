extends SignatureMove
## グラディエイターの効果(GameDesign.md 9章):攻撃するたび、駒の足元から闘技場の砂が扇に舞い上がり、
## 頭上に紅い馬毛の飾りの青銅の兜が現れてきらりと光り、砂粒が上へ戻っていく(恵与。闘技場の砂は落ちる暇がない)。

const SPRAY := 0.28
const GLINT := 0.1
## 砂の粒の数・飛ぶ速さ・重さ・半径、舞い上がる位置(駒の中心から)、兜の位置と大きさ。
const GRAINS := 18
const SPEED := 70.0
const GRAVITY := 90.0
const GRAIN := 2.0
const FEET := Vector2(0.0, 30.0)
const HELM := Vector2(0.0, -58.0)
const HELM_R := 11.0
const SEGMENTS := 14
const TOP := 86.0


func top_extent() -> float:
	return TOP * zoom


func impact_at() -> float:
	return SPRAY + GLINT


func draw(item: CanvasItem, t: float) -> void:
	if targets.is_empty():
		return
	var ci := item.get_canvas_item()
	var alpha := fade_alpha(t)
	var target := targets[0]
	var spray := phase(t, 0.0, SPRAY + GLINT)
	if spray > 0.0 and spray < 1.0:
		for i in range(GRAINS):
			var a := -PI * (0.12 + 0.76 * SignaturePaint.jitter(i, 61))
			var v := Vector2.from_angle(a) * SPEED * (0.5 + 0.5 * SignaturePaint.jitter(i, 62))
			var at := target + FEET + v * spray + Vector2(0.0, GRAVITY * spray * spray * 0.5)
			ShapePaint.circle(ci, at, GRAIN, Color(UiPalette.DUST, alpha * (1.0 - spray)))
	var helm := target + HELM * zoom
	_helm(item, helm, HELM_R * zoom, alpha * minf(phase(t, 0.0, SPRAY) * 2.0, 1.0))
	var after := phase(t, impact_at(), FADE)
	DuelPaint.flash(item, helm + Vector2(HELM_R * 0.5, -HELM_R * 0.4) * zoom, after, alpha)
	SignaturePaint.rising_grains(item, target, after, alpha)
	SignaturePaint.boon_ring(item, target, after, alpha)


## 右向きの青銅の兜:半球の鉢、広いつば、紅い馬毛の飾りの弧。
func _helm(item: CanvasItem, center: Vector2, r: float, alpha: float) -> void:
	if alpha <= 0.0:
		return
	var ci := item.get_canvas_item()
	var crest := PackedVector2Array()
	for i in range(SEGMENTS + 1):
		var a := lerpf(PI * 1.05, PI * 1.85, float(i) / float(SEGMENTS))
		crest.append(center + Vector2(cos(a), sin(a)) * r * 1.35)
	ShapePaint.polyline(ci, crest, Color(UiPalette.INK_950, alpha), r * 0.6 + 2.0, true)
	ShapePaint.polyline(ci, crest, Color(UiPalette.DUEL_CRIMSON, alpha), r * 0.6, true)
	var dome := PackedVector2Array()
	for i in range(SEGMENTS + 1):
		var a := lerpf(PI, TAU, float(i) / float(SEGMENTS))
		dome.append(center + Vector2(cos(a), sin(a)) * r)
	var dome_rim := PackedVector2Array(dome)
	dome_rim.append(dome[0])
	ShapePaint.polyline(ci, dome_rim, Color(UiPalette.INK_950, alpha), 3.0, true)
	ShapePaint.convex_polygon(ci, dome, Color(UiPalette.BRONZE, alpha))
	MirrorPaint.blob(item, center, Vector2(r * 1.7, r * 0.22), UiPalette.BRONZE, alpha)
