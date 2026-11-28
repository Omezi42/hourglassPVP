extends SignatureMove
## シェードの余砂(GameDesign.md 9章):砕けた駒の足元に黒い影溜まりが広がり、頭巾をかぶった影法師が身を起こして
## 床を這うように空き枠へ滑り、藤色の目が光ると金色の輪が広がる(恵与。倒した相手の影がまだ足元にいる)。

const POOL := 0.16
const RISE := 0.18
const GLIDE := 0.3
const GLARE := 0.12
## 足元(駒の中心から下へ)、影溜まりの半径、影法師の頭巾の半径と背丈、目の位置と大きさ。
const FOOT := 20.0
const PUDDLE := Vector2(36.0, 8.0)
const HOOD := Vector2(17.0, 15.0)
const HEIGHT := 50.0
const EYE := Vector2(4.0, 2.0)
const EYE_GAP := 6.5


func impact_at() -> float:
	return POOL + RISE + GLIDE + GLARE


func draw(item: CanvasItem, t: float) -> void:
	if targets.is_empty():
		return
	var alpha := fade_alpha(t)
	var start := from + Vector2(0.0, FOOT * zoom)
	var goal := targets[0] + Vector2(0.0, FOOT)
	var glide := ease(phase(t, POOL + RISE, GLIDE), 1.4)
	var foot := start.lerp(goal, glide)
	_trail(item, start, foot, alpha * (1.0 - phase(t, impact_at(), FADE)))
	var spread := ease(phase(t, 0.0, POOL), 0.5)
	MirrorPaint.blob(item, foot, PUDDLE * spread, UiPalette.SHADE_INK, alpha)
	var rise := ease(phase(t, POOL, RISE), 0.6)
	var glow := phase(t, POOL + RISE + GLIDE, GLARE)
	_figure(item, foot, rise, glow, alpha)
	SignaturePaint.boon_ring(item, targets[0], phase(t, impact_at(), FADE), alpha)


## 影溜まりが床を引きずった跡。
func _trail(item: CanvasItem, a: Vector2, b: Vector2, alpha: float) -> void:
	if alpha <= 0.0 or a.distance_to(b) < 1.0:
		return
	item.draw_line(a, b, Color(UiPalette.SHADE_INK, alpha * 0.5), PUDDLE.y * 1.6)


## 頭巾をかぶった影法師。`rise`(0→1)で足元から身を起こし、`glow`(0→1)で目が光る。
func _figure(item: CanvasItem, foot: Vector2, rise: float, glow: float, alpha: float) -> void:
	if alpha <= 0.0 or rise <= 0.0:
		return
	var ci := item.get_canvas_item()
	var h := HEIGHT * rise
	var hood := foot - Vector2(0.0, h)
	var body := PackedVector2Array(
		[
			hood + Vector2(-HOOD.x * 0.8, 0.0),
			hood + Vector2(HOOD.x * 0.8, 0.0),
			foot + Vector2(PUDDLE.x * 0.55, 0.0),
			foot + Vector2(-PUDDLE.x * 0.55, 0.0),
		]
	)
	ShapePaint.convex_polygon(
		ci, ForesightPaint.grown(body, (hood + foot) * 0.5, 1.6), Color(UiPalette.INK_950, alpha)
	)
	ShapePaint.convex_polygon(ci, body, Color(UiPalette.SHADE_INK, alpha))
	MirrorPaint.blob(item, hood, HOOD * rise, UiPalette.SHADE_INK, alpha)
	ShapePaint.arc(
		ci,
		hood,
		HOOD.x * rise,
		PI * 1.1,
		PI * 1.6,
		10,
		Color(UiPalette.SHADE_GLOW, alpha),
		2.0,
		true
	)
	var lit := 0.5 + 0.5 * glow
	for k in range(2):
		var side := -1.0 if k == 0 else 1.0
		var eye := hood + Vector2(side * EYE_GAP, 1.0) * rise
		ShapePaint.circle(
			ci, eye, EYE.x * 2.4 * glow, Color(UiPalette.SHADE_GLOW, alpha * 0.4 * glow)
		)
		ShapePaint.convex_polygon(
			ci,
			MirrorPaint.ellipse(eye, EYE * rise, -side * 0.35, 12),
			Color(UiPalette.IVORY.lerp(UiPalette.SHADE_GLOW, 1.0 - lit), alpha)
		)
