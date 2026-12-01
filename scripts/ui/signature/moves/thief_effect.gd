extends SignatureMove
## シーフの設置(GameDesign.md 9章):駒から紫の頭巾の影が弧を描いて相手の側へ忍び出て、影の奥で金の目が光ると
## 裏向きの札を1枚抱えて戻り、札は青白い写しになって自分の器へ飛び込む(静止。盗まれたことに気づくのは使おうとした時だ)。

const SNEAK := 0.22
const GRAB := 0.1
const RETURN := 0.18
const SLIP := 0.22
## 忍び出る先(相手の側への距離と横のずれ)、弧の高さ、頭巾の半分の大きさ、尾を引く影の数と間隔、目の位置と大きさ。
const DISTANCE := 88.0
const SIDE := 34.0
const ARC := 26.0
const HOOD := Vector2(13.0, 15.0)
const TRAIL := 4
const TRAIL_GAP := 0.06
const EYE := Vector2(4.5, 2.0)
const EYE_R := 1.8
const CARD_AT := Vector2(14.0, 6.0)
const HOOD_SEGMENTS := 16


func impact_at() -> float:
	return SNEAK + GRAB + RETURN + SLIP


func draw(item: CanvasItem, t: float) -> void:
	if targets.is_empty():
		return
	var alpha := fade_alpha(t)
	var own := targets[0]
	var far := from + (PeekPaint.toward_foe(from, own) * DISTANCE + Vector2(SIDE, 0.0)) * zoom
	var home := phase(t, SNEAK + GRAB, RETURN)
	for i in range(TRAIL, -1, -1):
		var lag := float(i) * TRAIL_GAP
		var s := _travel(t - lag, home)
		if t - lag < 0.0 or (home >= 1.0 and i > 0):
			continue
		var at := PourPaint.along(from, far, ARC, s)
		var shade := 1.0 if i == 0 else 0.3 * (1.0 - float(i) / float(TRAIL + 1))
		_hood(item, at, alpha * shade * (1.0 - phase(t, impact_at() - SLIP, SLIP * 0.5)), i == 0)
		if i == 0 and t >= SNEAK and home < 1.0:
			PeekPaint.card(item, at + CARD_AT * zoom, 0.3, alpha, false, zoom * 0.8)
	var slip := ease(phase(t, SNEAK + GRAB + RETURN, SLIP), 1.6)
	if slip > 0.0 and t < impact_at():
		PeekPaint.card(item, PourPaint.along(from, own, ARC, slip), slip * 0.5, alpha, true, zoom)
	SignaturePaint.pulse_ring(item, own, phase(t, impact_at(), FADE), alpha)


## 出どころ(0)から忍び出た先(1)までの進み。行きは0→1、戻りは1→0。
func _travel(t: float, home: float) -> float:
	if home > 0.0:
		return 1.0 - ease(home, 0.6)
	return ease(phase(t, 0.0, SNEAK), 0.6)


## 紫の頭巾。`eyes` が真なら影の奥に金の目が光る。
func _hood(item: CanvasItem, at: Vector2, alpha: float, eyes: bool) -> void:
	if alpha <= 0.0:
		return
	var ci := item.get_canvas_item()
	var half := HOOD * zoom
	var points := PackedVector2Array()
	for i in range(HOOD_SEGMENTS + 1):
		var a := PI + PI * float(i) / float(HOOD_SEGMENTS)
		points.append(at + Vector2(cos(a) * half.x, sin(a) * half.y))
	points.append(at + Vector2(half.x * 1.3, half.y * 0.5))
	points.append(at + Vector2(-half.x * 1.3, half.y * 0.5))
	ShapePaint.convex_polygon(
		ci, ForesightPaint.grown(points, at, 2.0), Color(UiPalette.INK_950, alpha)
	)
	ShapePaint.convex_polygon(ci, points, Color(UiPalette.HOOD_VIOLET, alpha))
	var face := MirrorPaint.ellipse(at + Vector2(0.0, -half.y * 0.2), half * 0.55)
	ShapePaint.convex_polygon(ci, face, Color(UiPalette.PEEK_DARK, alpha))
	if not eyes:
		return
	for side: float in [-1.0, 1.0]:
		ShapePaint.circle(
			ci,
			at + Vector2(EYE.x * side * zoom, -EYE.y * zoom - half.y * 0.2),
			EYE_R * zoom,
			Color(UiPalette.GOLD, alpha)
		)
