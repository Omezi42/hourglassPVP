extends SignatureMove
## ウォッチマンの常在(GameDesign.md 9章):相手が砂時計を出すたび、駒の頭上に黒鉄の角灯が灯って揺れ、橙の光の帯が
## 出てきた相手の駒を照らすと、駒の前で光が弾けて火花が散る(打撃。見られていると砂は急ぐ)。

const APPEAR := 0.12
const SHINE := 0.22
## 角灯の位置(駒の中心から)と硝子の半分の大きさ、屋根の高さ、揺れの振れ幅、光の帯の先の半分の幅。
const LAMP := Vector2(0.0, -76.0)
const GLASS := Vector2(8.0, 10.0)
const ROOF := 7.0
const SWAY := 0.25
const CONE := 20.0
const TOP := 100.0


func top_extent() -> float:
	return TOP * zoom


func impact_at() -> float:
	return APPEAR + SHINE


func draw(item: CanvasItem, t: float) -> void:
	if targets.is_empty():
		return
	var ci := item.get_canvas_item()
	var alpha := fade_alpha(t) * minf(phase(t, 0.0, APPEAR) * 1.5, 1.0)
	var target := targets[0]
	var lamp := from + LAMP * zoom
	var shine := ease(phase(t, APPEAR, SHINE), 0.5)
	if shine > 0.0:
		var tip := lamp.lerp(target, shine)
		var across := (tip - lamp).orthogonal().normalized() * CONE * zoom * shine
		var cone := PackedVector2Array([lamp, tip + across, tip - across])
		ShapePaint.convex_polygon(ci, cone, Color(UiPalette.FLAME, alpha * 0.28))
		ShapePaint.circle(ci, tip, CONE * zoom * shine, Color(UiPalette.FLAME, alpha * 0.22))
	_lantern(item, lamp, sin(t * TAU * 2.0) * SWAY * (1.0 - shine), alpha)
	DuelPaint.flash(item, target, phase(t, impact_at(), FADE), alpha)
	SignaturePaint.sparks(item, target, phase(t, impact_at(), FADE), alpha)


## 黒鉄の角灯。`at` は硝子の中心、`swing` で吊り元を軸に揺れる。
func _lantern(item: CanvasItem, at: Vector2, swing: float, alpha: float) -> void:
	if alpha <= 0.0:
		return
	var ci := item.get_canvas_item()
	var half := GLASS * zoom
	var pivot := at - Vector2(0.0, half.y + ROOF * zoom)
	var glass := PackedVector2Array(
		[at - half, at + Vector2(half.x, -half.y), at + half, at + Vector2(-half.x, half.y)]
	)
	var roof := PackedVector2Array(
		[at + Vector2(-half.x * 1.4, -half.y), pivot, at + Vector2(half.x * 1.4, -half.y)]
	)
	glass = _swung(glass, pivot, swing)
	roof = _swung(roof, pivot, swing)
	var center := pivot + (at - pivot).rotated(swing)
	ShapePaint.circle(ci, center, half.x * 2.6, Color(UiPalette.FLAME, alpha * 0.25))
	ShapePaint.convex_polygon(
		ci,
		ForesightPaint.grown(glass, center, 3.0),
		Color(UiPalette.SEAL_IRON.darkened(0.5), alpha)
	)
	ShapePaint.convex_polygon(ci, glass, Color(UiPalette.TOLL_BRASS, alpha))
	ShapePaint.circle(
		ci, center + Vector2(0.0, half.y * 0.2), half.x * 0.5, Color(UiPalette.FLAME, alpha)
	)
	ShapePaint.circle(
		ci, center + Vector2(0.0, half.y * 0.3), half.x * 0.25, Color(UiPalette.IVORY, alpha)
	)
	ShapePaint.convex_polygon(
		ci, ForesightPaint.grown(roof, center, 1.6), Color(UiPalette.INK_950, alpha)
	)
	ShapePaint.convex_polygon(ci, roof, Color(UiPalette.SEAL_IRON.darkened(0.3), alpha))
	ShapePaint.circle(ci, pivot, 2.6 * zoom, Color(UiPalette.SEAL_BRASS, alpha))


func _swung(points: PackedVector2Array, pivot: Vector2, angle: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for point in points:
		out.append(pivot + (point - pivot).rotated(angle))
	return out
