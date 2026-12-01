extends SignatureMove
## スクワイアの設置(GameDesign.md 9章):従者から鞘に収めた主の剣が回りながら弧を描いて味方の駒へ飛び、
## 駒の脇へ柄を上にしてとんと突き立ち、金の輪が広がる(恵与。主の剣を持って先に走る)。

const FLY := 0.34
const PLANT := 0.08
## 弧の高さ、回る量(ラジアン)、突き立つ位置(駒の中心から)、剣の長さ・鞘の太さ・鍔の半分の長さ。
const ARC := 64.0
const SPIN := TAU * 1.25
const STAND := Vector2(-30.0, 4.0)
const LENGTH := 54.0
const SHEATH := 4.6
const GUARD := 7.0


func impact_at() -> float:
	return FLY + PLANT


func draw(item: CanvasItem, t: float) -> void:
	if targets.is_empty():
		return
	var alpha := fade_alpha(t)
	var target := targets[0]
	var fly := ease(phase(t, 0.0, FLY), 0.8)
	var plant := phase(t, FLY, PLANT)
	var at := PourPaint.along(from, target + STAND, ARC, fly) + Vector2(0.0, 4.0 * plant)
	_sheathed(item, at, -PI * 0.5 + SPIN * (1.0 - fly), alpha)
	SignaturePaint.boon_ring(item, target, phase(t, impact_at(), FADE), alpha)


## 鞘に収めた剣。`center` は剣の中ほど、`angle` は柄の向き(-PI/2で柄が上)。
func _sheathed(item: CanvasItem, center: Vector2, angle: float, alpha: float) -> void:
	var ci := item.get_canvas_item()
	var dir := Vector2.from_angle(angle)
	var across := dir.orthogonal() * GUARD
	var guard := center + dir * LENGTH * 0.18
	var hilt := guard + dir * LENGTH * 0.2
	var tip := center - dir * LENGTH * 0.5
	var sheath := PackedVector2Array([guard, tip])
	ShapePaint.polyline(ci, sheath, Color(UiPalette.INK_950, alpha), SHEATH + 2.0, true)
	ShapePaint.polyline(ci, sheath, Color(UiPalette.DUEL_GRIP, alpha), SHEATH, true)
	var chape := PackedVector2Array([tip + dir * 6.0, tip])
	ShapePaint.polyline(ci, chape, Color(UiPalette.GOLD, alpha), SHEATH - 0.6, true)
	var grip := PackedVector2Array([guard, hilt])
	ShapePaint.polyline(ci, grip, Color(UiPalette.INK_950, alpha), 5.0, true)
	ShapePaint.polyline(ci, grip, Color(UiPalette.DUEL_GRIP.lightened(0.15), alpha), 3.2, true)
	var bar := PackedVector2Array([guard - across, guard + across])
	ShapePaint.polyline(ci, bar, Color(UiPalette.INK_950, alpha), 4.6, true)
	ShapePaint.polyline(ci, bar, Color(UiPalette.GOLD, alpha), 3.0, true)
	ShapePaint.circle(ci, hilt, 4.2, Color(UiPalette.INK_950, alpha))
	ShapePaint.circle(ci, hilt, 3.0, Color(UiPalette.GOLD, alpha))
