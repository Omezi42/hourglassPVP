extends SignatureMove
## スタシスの設置(GameDesign.md 9章):相手の駒の胴に重なって半円の日時計が現れ、指時針の影が盤の上を伸びていくところへ
## 鉄の釘が落ちて影の先を打ち留め、影がぴたりと止まる(恵与。伸びかけた影がそこで止まった)。

const APPEAR := 0.14
const SWEEP := 0.3
const PIN := 0.14
## 日時計の中心(駒の中心から。駒の上端が卓の端に近いため胴に重ねる)と盤の半径、影の振れ始め・止まる角度、釘の落ち始めの高さと頭の半径。
const DIAL := Vector2(0.0, 6.0)
const RADIUS := Vector2(34.0, 24.0)
const SHADOW_FROM := -2.6
const SHADOW_TO := -0.6
const NAIL_DROP := 46.0
const NAIL := 4.2
const SEGMENTS := 20


func impact_at() -> float:
	return APPEAR + SWEEP + PIN


func draw(item: CanvasItem, t: float) -> void:
	if targets.is_empty():
		return
	var alpha := fade_alpha(t) * minf(phase(t, 0.0, APPEAR) * 1.6, 1.0)
	var center := targets[0] + DIAL
	var sweep := ease(phase(t, APPEAR * 0.5, SWEEP + PIN), 0.7)
	var angle := lerpf(SHADOW_FROM, SHADOW_TO, sweep)
	var tip := center + Vector2(cos(angle) * RADIUS.x, sin(angle) * RADIUS.y) * 0.86
	_dial(item, center, tip, alpha)
	var pin := ease(phase(t, APPEAR + SWEEP, PIN), 2.4)
	if pin > 0.0:
		var nail := tip - Vector2(0.0, NAIL_DROP * (1.0 - pin))
		var ci := item.get_canvas_item()
		item.draw_line(nail, nail + Vector2(0.0, 7.0), Color(UiPalette.SEAL_IRON, alpha), 2.0)
		ShapePaint.circle(ci, nail, NAIL + 1.6, Color(UiPalette.INK_950, alpha))
		ShapePaint.circle(ci, nail, NAIL, Color(UiPalette.SEAL_IRON, alpha))
	SignaturePaint.boon_ring(item, targets[0], phase(t, impact_at(), FADE), alpha)


## 半円の盤・時刻線・中心から `tip` へ伸びる濃い影・斜めに立つ指時針。
func _dial(item: CanvasItem, center: Vector2, tip: Vector2, alpha: float) -> void:
	if alpha <= 0.0:
		return
	var ci := item.get_canvas_item()
	var half := PackedVector2Array([center])
	for i in range(SEGMENTS + 1):
		var a := PI + PI * float(i) / float(SEGMENTS)
		half.append(center + Vector2(cos(a) * RADIUS.x, sin(a) * RADIUS.y))
	ShapePaint.convex_polygon(ci, _grown(half, center, 1.8), Color(UiPalette.INK_950, alpha))
	ShapePaint.convex_polygon(ci, half, Color(UiPalette.IVORY, alpha))
	for i in range(1, 8):
		var a := PI + PI * float(i) / 8.0
		var out := Vector2(cos(a) * RADIUS.x, sin(a) * RADIUS.y)
		item.draw_line(center + out * 0.4, center + out * 0.82, Color(UiPalette.FAINT, alpha), 1.2)
	var side := (tip - center).orthogonal().normalized() * 3.4
	ShapePaint.convex_polygon(
		ci,
		PackedVector2Array([center + side, center - side, tip]),
		Color(UiPalette.STASIS_SHADOW, alpha * 0.9)
	)
	var gnomon := PackedVector2Array(
		[center + Vector2(-3.0, 0.0), center + Vector2(3.0, 0.0), center + Vector2(-8.0, -18.0)]
	)
	ShapePaint.convex_polygon(ci, gnomon, Color(UiPalette.SEAL_BRASS, alpha))


static func _grown(points: PackedVector2Array, center: Vector2, by: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for point in points:
		out.append(
			(
				point + (point - center).normalized() * by
				if point != center
				else point + Vector2(0.0, by)
			)
		)
	return out
