extends SignatureMove
## マリオネットの落砂(GameDesign.md 9章):駒の頭上に十字に組んだ白木の操り木が現れ、紅い操り糸が相手の駒それぞれへ垂れる。
## 操り木が2度ぐいと傾くたびに糸が揺れ、最後に攻撃される駒への糸がぴんと張って火花が散る(打撃。糸の先で誰かが踊っている)。

const APPEAR := 0.12
const DROP := 0.2
const JERKS := 2
const JERK := 0.14
## 操り木の中心(駒の中心から)・横木の半幅と太さ・縦木の半長、傾く角度、糸の垂れ。
const CROSS := Vector2(0.0, -94.0)
const BAR_HALF := 30.0
const BAR_W := 6.0
const FOOT_HALF := 9.0
const TILT := 0.22
const SAG := 22.0
## 相手の駒の横の位置を、横木の上の糸の掛け位置へ縮める割合。
const HOOK_SPREAD := 0.25
const TOP := 112.0


func top_extent() -> float:
	return TOP * zoom


func impact_at() -> float:
	return APPEAR + DROP + JERK * float(JERKS)


func draw(item: CanvasItem, t: float) -> void:
	if targets.is_empty():
		return
	var alpha := fade_alpha(t) * minf(phase(t, 0.0, APPEAR) * 1.5, 1.0)
	var target := targets[0]
	var lingering := alpha * (1.0 - phase(t, impact_at(), FADE))
	var center := from + CROSS * zoom
	var jerk := phase(t, APPEAR + DROP, JERK * float(JERKS))
	var tilt := TILT * sin(jerk * PI * float(JERKS)) * signf(target.x - center.x + 0.001)
	var reach := ease(phase(t, APPEAR, DROP), 0.6)
	var puppets: Array[Vector2] = foes.duplicate() if not foes.is_empty() else targets.duplicate()
	if not puppets.has(target):
		puppets.append(target)
	for unit in puppets:
		var taut := unit == target
		var spread := clampf((unit.x - center.x) * HOOK_SPREAD, -BAR_HALF, BAR_HALF)
		var hook := center + Vector2(spread * zoom, 0.0).rotated(tilt)
		var slack := SAG * (1.0 - (jerk if taut else jerk * 0.4))
		var width := 1.3 if taut else 0.8
		TurncoatPaint.cord(
			item,
			hook,
			unit + Vector2(0.0, -18.0) * zoom,
			-slack,
			reach,
			lingering * (1.0 if taut else 0.75),
			width
		)
	_cross(item, center, tilt, alpha)
	SignaturePaint.sparks(item, target, phase(t, impact_at(), FADE), alpha)


## 十字に組んだ白木の操り木(横木と縦木、両端の紅い握り、中心の金の鋲)。
func _cross(item: CanvasItem, center: Vector2, tilt: float, alpha: float) -> void:
	if alpha <= 0.0:
		return
	var ci := item.get_canvas_item()
	var bar := Vector2(BAR_HALF, 0.0).rotated(tilt) * zoom
	var foot := Vector2(0.0, FOOT_HALF).rotated(tilt) * zoom
	for pair: PackedVector2Array in [
		PackedVector2Array([center - bar, center + bar]),
		PackedVector2Array([center - foot, center + foot])
	]:
		ShapePaint.polyline(ci, pair, Color(UiPalette.INK_950, alpha), (BAR_W + 2.6) * zoom, true)
		ShapePaint.polyline(ci, pair, Color(UiPalette.BIRCH, alpha), BAR_W * zoom, true)
	for k in range(2):
		var end := center + bar * (-1.0 if k == 0 else 1.0)
		ShapePaint.circle(ci, end, 5.6 * zoom, Color(UiPalette.INK_950, alpha))
		ShapePaint.circle(ci, end, 4.2 * zoom, Color(UiPalette.TURN_CORD, alpha))
	ShapePaint.circle(ci, center, 3.8 * zoom, Color(UiPalette.INK_950, alpha))
	ShapePaint.circle(ci, center, 2.6 * zoom, Color(UiPalette.KINTSUGI, alpha))
