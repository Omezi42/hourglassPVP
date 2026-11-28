extends SignatureMove
## ツインズの設置(GameDesign.md 9章):駒の頭上に空色と珊瑚色の二つの玉が銀の糸で結ばれて互いを回り、糸が切れると
## 珊瑚色の玉が空き枠へ弧を描いて飛び、空色の玉は駒へ戻って、空き枠に金色の輪が広がる(恵与。どちらが先に生まれたかは誰も覚えていない)。

const APPEAR := 0.12
const ORBIT := 0.3
const PART := 0.3
## 回る中心(駒の中心から)と回る半径(手前へ倒した楕円)、回る量、玉の半径、飛ぶ弧の高さ。
const HUB := Vector2(0.0, -72.0)
const ORBIT_R := Vector2(22.0, 8.0)
const TURNS := 1.5
const ORB := 9.0
const ARC := 50.0
const TOP := 90.0


func top_extent() -> float:
	return TOP * zoom


func impact_at() -> float:
	return APPEAR + ORBIT + PART


func draw(item: CanvasItem, t: float) -> void:
	if targets.is_empty():
		return
	var alpha := fade_alpha(t) * minf(phase(t, 0.0, APPEAR) * 1.5, 1.0)
	var hub := from + HUB * zoom
	var spin := TAU * TURNS * ease(phase(t, 0.0, APPEAR + ORBIT), 0.8)
	var r := ORBIT_R * zoom * ease(phase(t, 0.0, APPEAR), 0.5)
	var sky := hub + Vector2(cos(spin) * r.x, sin(spin) * r.y)
	var coral := hub - Vector2(cos(spin) * r.x, sin(spin) * r.y)
	var part := phase(t, APPEAR + ORBIT, PART)
	if part <= 0.0:
		item.draw_line(sky, coral, Color(UiPalette.MIRROR_RIM, alpha * 0.8), 1.6)
	else:
		coral = PourPaint.along(coral, targets[0], ARC, ease(part, 0.8))
		sky = sky.lerp(from, ease(part, 1.6))
	var sky_alpha := alpha * (1.0 - part)
	if sin(spin) < 0.0:
		_orb(item, sky, UiPalette.TWIN_SKY, sky_alpha)
		_orb(item, coral, UiPalette.TWIN_CORAL, alpha)
	else:
		_orb(item, coral, UiPalette.TWIN_CORAL, alpha)
		_orb(item, sky, UiPalette.TWIN_SKY, sky_alpha)
	SignaturePaint.boon_ring(item, targets[0], phase(t, impact_at(), FADE), alpha)


func _orb(item: CanvasItem, at: Vector2, color: Color, alpha: float) -> void:
	if alpha <= 0.0:
		return
	var ci := item.get_canvas_item()
	ShapePaint.circle(ci, at, ORB + 1.8, Color(UiPalette.INK_950, alpha))
	ShapePaint.circle(ci, at, ORB, Color(color, alpha))
	ShapePaint.circle(
		ci, at + Vector2(-2.0, -2.2), ORB * 0.32, Color(UiPalette.IVORY, alpha * 0.85)
	)
