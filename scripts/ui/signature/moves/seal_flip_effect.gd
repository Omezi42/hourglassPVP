extends SignatureMove
## シールの設置(GameDesign.md 9章):駒の頭上から紅い蝋の滴が弧を描いて相手の駒へ落ちて広がり、上から真鍮の印章が
## どんと押されて、砂時計の紋の付いた紅い封蝋が駒の胸に残る(払拭。封蝋の向こうは誰も覗けない)。

const FLY := 0.26
const SPREAD := 0.12
const PRESS := 0.18
## 滴の出どころ(駒の中心から)と弧の高さ、滴の半径、封蝋の半径、印章の落ち始めの高さと大きさ、紋の大きさ。
const DROP_FROM := Vector2(0.0, -70.0)
const ARC := 36.0
const DROP := 6.0
const SEAL := 15.0
const STAMP_DROP := 40.0
const STAMP := Vector2(11.0, 14.0)
const MARK := 6.0
const LOBES := 9
const TOP := 90.0


func top_extent() -> float:
	return TOP * zoom


func impact_at() -> float:
	return FLY + SPREAD + PRESS


func draw(item: CanvasItem, t: float) -> void:
	if targets.is_empty():
		return
	var ci := item.get_canvas_item()
	var alpha := fade_alpha(t)
	var target := targets[0]
	var fly := phase(t, 0.0, FLY)
	if fly < 1.0:
		var at := PourPaint.along(from + DROP_FROM * zoom, target, ARC, ease(fly, 1.6))
		ShapePaint.circle(ci, at, DROP + 1.6, Color(UiPalette.INK_950, alpha))
		ShapePaint.circle(ci, at, DROP, Color(UiPalette.WAX_RED, alpha))
	var spread := ease(phase(t, FLY, SPREAD), 0.4)
	if spread > 0.0:
		_seal(item, target, SEAL * spread, alpha, phase(t, impact_at(), 0.01))
	var press := phase(t, FLY + SPREAD * 0.5, PRESS)
	if press > 0.0 and t < impact_at() + FADE * 0.5:
		var lift := STAMP_DROP * (1.0 - ease(press, 2.4))
		if t > impact_at():
			lift = STAMP_DROP * ease(phase(t, impact_at(), FADE * 0.5), 0.5)
		_stamp(
			item,
			target - Vector2(0.0, lift + STAMP.y),
			alpha * (1.0 - phase(t, impact_at(), FADE * 0.5))
		)
	SignaturePaint.drain_ring(item, target, phase(t, impact_at(), FADE), alpha)


## 縁の波打つ紅い封蝋。`marked` が1なら砂時計の紋が押されている。
func _seal(item: CanvasItem, at: Vector2, radius: float, alpha: float, marked: float) -> void:
	var ci := item.get_canvas_item()
	var rim := PackedVector2Array()
	for i in range(LOBES * 3):
		var a := TAU * float(i) / float(LOBES * 3)
		rim.append(at + Vector2.from_angle(a) * radius * (1.0 + 0.08 * sin(a * LOBES)))
	ShapePaint.convex_polygon(
		ci,
		MirrorPaint.ellipse(at, Vector2.ONE * (radius * 1.08 + 1.6)),
		Color(UiPalette.INK_950, alpha)
	)
	ShapePaint.convex_polygon(ci, rim, Color(UiPalette.WAX_RED, alpha))
	if marked <= 0.0:
		return
	var dark := Color(UiPalette.INK_950, alpha * 0.55 * marked)
	ShapePaint.arc(ci, at, radius * 0.7, 0.0, TAU, 20, dark, 1.6, true)
	var m := MARK
	ShapePaint.convex_polygon(
		ci, PackedVector2Array([at + Vector2(-m * 0.6, -m), at + Vector2(m * 0.6, -m), at]), dark
	)
	ShapePaint.convex_polygon(
		ci, PackedVector2Array([at, at + Vector2(m * 0.6, m), at + Vector2(-m * 0.6, m)]), dark
	)


## 真鍮の印章(柄の付いた判)。`bottom` は判の面の中心。
func _stamp(item: CanvasItem, bottom: Vector2, alpha: float) -> void:
	if alpha <= 0.0:
		return
	var ci := item.get_canvas_item()
	var face := Rect2(bottom - Vector2(STAMP.x, 4.0), Vector2(STAMP.x * 2.0, 8.0))
	var grip := Rect2(bottom - Vector2(3.5, STAMP.y * 1.6), Vector2(7.0, STAMP.y * 1.3))
	for rect in [face, grip]:
		ShapePaint.convex_polygon(
			ci,
			UiPaint.rounded_rect_points_uniform(rect.grow(1.6), 3.0, 3),
			Color(UiPalette.INK_950, alpha)
		)
		ShapePaint.convex_polygon(
			ci,
			UiPaint.rounded_rect_points_uniform(rect, 2.4, 3),
			Color(UiPalette.SEAL_BRASS, alpha)
		)
	var knob := bottom - Vector2(0.0, STAMP.y * 1.7)
	ShapePaint.circle(ci, knob, 6.6, Color(UiPalette.INK_950, alpha))
	ShapePaint.circle(ci, knob, 5.0, Color(UiPalette.WAX_RED, alpha))
