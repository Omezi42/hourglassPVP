extends SignatureMove
## ヤヌスの設置(GameDesign.md 9章):駒の頭上に金と銀を半分ずつ合わせた双面の牌が現れて半回転し、駒と相手のHPの器の
## あいだを金と銀の2本の筋が逆向きの弧で行き交って交差すると、水色の反転の輪が両端に広がる(反転。二つの顔は互いの傷を知らない)。

const APPEAR := 0.1
const TURN := 0.24
const SWAP := 0.3
## 牌の位置(駒の中心から)と半径、筋の弧の高さと太さ。
const MEDAL := Vector2(0.0, -76.0)
const MEDAL_R := 14.0
const ARC := 70.0
const STREAM := 4.0
const STEPS := 17
const TOP := 100.0


func top_extent() -> float:
	return TOP * zoom


func impact_at() -> float:
	return APPEAR + TURN + SWAP


func sound() -> int:
	return SoundBank.Sfx.SIG_JANUS


func draw(item: CanvasItem, t: float) -> void:
	if targets.is_empty():
		return
	var alpha := fade_alpha(t) * minf(phase(t, 0.0, APPEAR) * 1.5, 1.0)
	var target := targets[0]
	var medal := from + MEDAL * zoom
	_medal(item, medal, phase(t, APPEAR, TURN), alpha)
	var swap := ease(phase(t, APPEAR + TURN, SWAP), 0.7)
	var tail := ease(phase(t, impact_at(), FADE), 0.5)
	_stream(item, medal, target, ARC, tail, swap, UiPalette.GOLD, alpha)
	_stream(item, target, medal, -ARC, tail, swap, UiPalette.MIRROR_RIM, alpha)
	MirrorPaint.spin_ring(item, target, phase(t, impact_at(), FADE), alpha)
	MirrorPaint.spin_ring(item, medal, phase(t, impact_at(), FADE), alpha)


## 金と銀を半分ずつ合わせた牌。`turn`(0→1)で縦の軸を中心に半回転し、左右の色が入れ替わる。
func _medal(item: CanvasItem, at: Vector2, turn: float, alpha: float) -> void:
	if alpha <= 0.0:
		return
	var ci := item.get_canvas_item()
	var squash := absf(cos(turn * PI))
	var r := MEDAL_R * zoom
	var swapped := turn >= 0.5
	var left := UiPalette.MIRROR_RIM if swapped else UiPalette.GOLD
	var right := UiPalette.GOLD if swapped else UiPalette.MIRROR_RIM
	ShapePaint.convex_polygon(
		ci,
		MirrorPaint.ellipse(at, Vector2(r * squash + 2.6, r + 2.6)),
		Color(UiPalette.INK_950, alpha)
	)
	for side: float in [-1.0, 1.0]:
		var half := PackedVector2Array([at + Vector2(0.0, -r)])
		for i in range(1, 12):
			var a := PI * 0.5 - PI * float(i) / 12.0
			half.append(at + Vector2(cos(a) * r * squash * side, -sin(a) * r))
		half.append(at + Vector2(0.0, r))
		ShapePaint.convex_polygon(ci, half, Color(left if side < 0.0 else right, alpha))
	ShapePaint.polyline(
		ci,
		PackedVector2Array([at + Vector2(0.0, -r), at + Vector2(0.0, r)]),
		Color(UiPalette.GOLD, alpha),
		1.6,
		true
	)


## 弧を描いて `a` から `b` へ流れる筋。`tail` から `head` まで(どちらも0→1)を描く。
func _stream(
	item: CanvasItem,
	a: Vector2,
	b: Vector2,
	lift: float,
	tail: float,
	head: float,
	color: Color,
	alpha: float
) -> void:
	if alpha <= 0.0 or head <= tail:
		return
	var points := PackedVector2Array()
	for i in range(STEPS):
		points.append(PourPaint.along(a, b, lift, lerpf(tail, head, float(i) / float(STEPS - 1))))
	var ci := item.get_canvas_item()
	ShapePaint.polyline(ci, points, Color(UiPalette.INK_950, alpha), STREAM + 2.6, true)
	ShapePaint.polyline(ci, points, Color(color, alpha), STREAM, true)
	ShapePaint.circle(ci, points[points.size() - 1], STREAM * 1.4, Color(color, alpha))
