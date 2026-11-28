extends SignatureMove
## マスクの設置(GameDesign.md 9章):駒の頭上に金で縁取った紫の舞踏会の仮面が現れ、相手の駒へ弧を描いて飛んで
## 顔に重なると、駒からくすんだ粒が仮面へ吸い取られ、仮面は駒の頭上へ戻っていく(払拭。顔だけでなく癖まで写す)。

const APPEAR := 0.14
const FLY := 0.26
const SIP := 0.26
## 仮面の中心(駒の中心から)、相手の駒の顔の高さ、飛ぶ弧の高さ、仮面の片翼の半径と翼の間隔、吸い取る粒の数。
const MASK := Vector2(0.0, -84.0)
const FACE := Vector2(0.0, -8.0)
const ARC := 40.0
const WING := Vector2(16.0, 10.5)
const WING_GAP := 13.0
const MOTES := 6
const TOP := 104.0


func top_extent() -> float:
	return TOP * zoom


func impact_at() -> float:
	return APPEAR + FLY + SIP


func draw(item: CanvasItem, t: float) -> void:
	if targets.is_empty():
		return
	var alpha := fade_alpha(t) * minf(phase(t, 0.0, APPEAR) * 1.5, 1.0)
	var home := from + MASK * zoom
	var face := targets[0] + FACE
	var at := PourPaint.along(home, face, ARC, ease(phase(t, APPEAR, FLY), 0.6))
	if t >= impact_at():
		at = PourPaint.along(face, home, ARC, ease(phase(t, impact_at(), FADE), 0.5))
	var sip := phase(t, APPEAR + FLY, SIP)
	_motes(item, targets[0], face, sip, alpha)
	_mask(item, at, alpha)
	SignaturePaint.drain_ring(item, targets[0], phase(t, impact_at(), FADE), alpha)


## 相手の駒から仮面へ吸い上げられるくすんだ粒。
func _motes(item: CanvasItem, unit: Vector2, face: Vector2, progress: float, alpha: float) -> void:
	if progress <= 0.0 or progress >= 1.0:
		return
	var ci := item.get_canvas_item()
	for i in range(MOTES):
		var s := clampf(progress * 1.6 - float(i) * 0.1, 0.0, 1.0)
		if s <= 0.0 or s >= 1.0:
			continue
		var start := unit + Vector2((SignaturePaint.jitter(i, 51) - 0.5) * 44.0, 22.0)
		var at := start.lerp(face, ease(s, 1.6))
		ShapePaint.circle(ci, at, 2.6, Color(UiPalette.DRAIN_TRAIL, alpha * (1.0 - s * 0.5)))


## 二つの翼を合わせた仮面。金の縁、暗い目の穴、右の端の白い羽根。
func _mask(item: CanvasItem, at: Vector2, alpha: float) -> void:
	if alpha <= 0.0:
		return
	var ci := item.get_canvas_item()
	var feather := at + Vector2(WING_GAP + WING.x * 1.2, -WING.y * 1.1)
	MirrorPaint.blob(item, feather, Vector2(5.0, 13.0), UiPalette.IVORY, alpha, 0.7)
	var layers := [
		[3.6, UiPalette.INK_950], [2.0, UiPalette.KINTSUGI], [0.0, UiPalette.MASK_VIOLET]
	]
	for layer: Array in layers:
		for k in range(2):
			var side := -1.0 if k == 0 else 1.0
			var c := at + Vector2(side * WING_GAP, 0.0)
			var grow: float = layer[0]
			var color: Color = layer[1]
			ShapePaint.convex_polygon(
				ci,
				MirrorPaint.ellipse(c, WING + Vector2(grow, grow), side * 0.12),
				Color(color, alpha)
			)
	for k in range(2):
		var side := -1.0 if k == 0 else 1.0
		var eye := at + Vector2(side * (WING_GAP - 1.0), 0.5)
		ShapePaint.convex_polygon(
			ci,
			MirrorPaint.ellipse(eye, Vector2(7.0, 3.4), -side * 0.3),
			Color(UiPalette.INK_950, alpha)
		)
