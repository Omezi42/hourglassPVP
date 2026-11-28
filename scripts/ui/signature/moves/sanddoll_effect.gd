extends SignatureMove
## 砂人形(GameDesign.md 9章):撃った位置から砂の筋が弧を描いて相手の駒の頭上へ注ぎ、駒の足元から顔の無い
## 砂色の人形の型が積もり上がって駒にかぶさると、水色の輪が広がる(反転。「その姿のほうがよく似合う」)。

const POUR := 0.34
const MOLD := 0.3
## 筋が注ぐ先(駒の中心から上へ)と弧の高さ、人形の胴と頭の半径と頭の高さ。
const SPOUT := 44.0
const ARC := 70.0
const BODY := Vector2(20.0, 22.0)
const HEAD := 13.0
const HEAD_Y := 26.0
const GRAINS := 8


func impact_at() -> float:
	return POUR + MOLD


func draw(item: CanvasItem, t: float) -> void:
	if targets.is_empty():
		return
	var alpha := fade_alpha(t)
	var target := targets[0]
	var spout := target - Vector2(0.0, SPOUT)
	var head := ease(phase(t, 0.0, POUR), 0.7)
	var tail := ease(phase(t, POUR * 0.6, POUR), 1.2)
	PourPaint.stream(item, from, spout, ARC, head, tail, alpha, 1.0, SignaturePaint.SAND)
	var mold := phase(t, POUR * 0.8, MOLD)
	_falling(item, spout, target, mold, alpha)
	_doll(item, target, ease(mold, 0.6), alpha)
	MirrorPaint.spin_ring(item, target, phase(t, impact_at(), FADE), alpha)


## 頭上から駒へ降りる砂粒。
func _falling(item: CanvasItem, a: Vector2, b: Vector2, progress: float, alpha: float) -> void:
	if progress <= 0.0 or progress >= 1.0:
		return
	var ci := item.get_canvas_item()
	for i in range(GRAINS):
		var s := fmod(progress * 2.0 + float(i) / float(GRAINS), 1.0)
		var at := a.lerp(b, s) + Vector2((SignaturePaint.jitter(i, 61) - 0.5) * 18.0, 0.0)
		ShapePaint.circle(ci, at, 2.0, Color(SignaturePaint.SAND, alpha * (1.0 - progress * 0.5)))


## 顔の無い砂の人形の型。`grown`(0→1)で足元から積もり上がる(上の縁が下から上がってくる)。
func _doll(item: CanvasItem, foot_center: Vector2, grown: float, alpha: float) -> void:
	if alpha <= 0.0 or grown <= 0.0:
		return
	var ci := item.get_canvas_item()
	var base := foot_center + Vector2(0.0, BODY.y)
	var body_c := base - Vector2(0.0, BODY.y * grown)
	var body := MirrorPaint.ellipse(body_c, Vector2(BODY.x, BODY.y * grown))
	ShapePaint.convex_polygon(
		ci, ForesightPaint.grown(body, body_c, 1.8), Color(UiPalette.INK_950, alpha)
	)
	ShapePaint.convex_polygon(ci, body, Color(SignaturePaint.SAND, alpha * 0.92))
	var head_rise := clampf((grown - 0.6) / 0.4, 0.0, 1.0)
	if head_rise > 0.0:
		var head := foot_center - Vector2(0.0, HEAD_Y * head_rise)
		ShapePaint.circle(ci, head, HEAD * head_rise + 1.8, Color(UiPalette.INK_950, alpha))
		ShapePaint.circle(ci, head, HEAD * head_rise, Color(SignaturePaint.SAND, alpha))
		ShapePaint.circle(
			ci,
			head + Vector2(-HEAD * 0.4, -HEAD * 0.4) * head_rise,
			HEAD * 0.25 * head_rise,
			Color(UiPalette.IVORY, alpha * 0.5)
		)
