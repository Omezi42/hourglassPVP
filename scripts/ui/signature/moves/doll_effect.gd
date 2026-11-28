extends SignatureMove
## ドールの余砂(GameDesign.md 9章):砕けた駒から紅い入れ子人形が跳ね上がり、くるりと回りながら空き枠へ弧を描いて
## 跳んで着地し、ぽんと弾んで金色の輪が広がる(恵与。抱いていた人形は持ち主に似てくる)。

const POP := 0.16
const HOP := 0.34
const LAND := 0.14
## 跳ね上がる高さ・跳ぶ弧の高さ、人形の胴と頭の半径、顔の半径、着地でつぶれる量。
const RISE := 36.0
const ARC := 56.0
const BODY := Vector2(15.0, 16.0)
const HEAD := 11.0
const FACE := 7.0
const SQUASH := 0.22
const TOP := 76.0


func top_extent() -> float:
	return TOP * zoom


func impact_at() -> float:
	return POP + HOP + LAND


func draw(item: CanvasItem, t: float) -> void:
	if targets.is_empty():
		return
	var alpha := fade_alpha(t) * minf(phase(t, 0.0, POP) * 2.0, 1.0)
	var perch := from - Vector2(0.0, RISE * zoom)
	var at := from.lerp(perch, ease(phase(t, 0.0, POP), 0.4))
	var hop := phase(t, POP, HOP)
	var turn := 0.0
	if hop > 0.0:
		at = PourPaint.along(perch, targets[0], ARC, ease(hop, 0.9))
		turn = TAU * ease(hop, 0.8)
	var land := phase(t, POP + HOP, LAND)
	var squash := SQUASH * sin(land * PI)
	_doll(item, at, Vector2(1.0 + squash, 1.0 - squash), turn, alpha)
	SignaturePaint.boon_ring(item, targets[0], phase(t, impact_at(), FADE), alpha)


## 入れ子人形。`at` は胴の中心、`squash` で着地のつぶれ(横へ広がり縦に縮む)、`turn` で回る。
func _doll(item: CanvasItem, at: Vector2, squash: Vector2, turn: float, alpha: float) -> void:
	if alpha <= 0.0:
		return
	var ci := item.get_canvas_item()
	var place := func(v: Vector2) -> Vector2: return at + (v * squash).rotated(turn)
	var head: Vector2 = place.call(Vector2(0.0, -BODY.y - HEAD * 0.5))
	MirrorPaint.blob(item, at, BODY * squash, UiPalette.DOLL_RED, alpha, turn)
	ShapePaint.circle(ci, head, HEAD + MirrorPaint.EDGE, Color(UiPalette.INK_950, alpha))
	ShapePaint.circle(ci, head, HEAD, Color(UiPalette.DOLL_RED, alpha))
	var apron: Vector2 = place.call(Vector2(0.0, 3.0))
	MirrorPaint.blob(item, apron, Vector2(9.0, 10.0) * squash, UiPalette.IVORY, alpha, turn)
	ShapePaint.circle(ci, apron, 3.5, Color(UiPalette.KINTSUGI, alpha))
	var face: Vector2 = place.call(Vector2(0.0, -BODY.y - HEAD * 0.5 + 1.0))
	ShapePaint.circle(ci, face, FACE, Color(UiPalette.IVORY, alpha))
	for k in range(2):
		var side := -1.0 if k == 0 else 1.0
		var eye := face + Vector2(side * 2.8, -0.8).rotated(turn)
		var cheek := face + Vector2(side * 4.0, 2.2).rotated(turn)
		ShapePaint.circle(ci, eye, 1.2, Color(UiPalette.INK_950, alpha))
		ShapePaint.circle(ci, cheek, 1.6, Color(UiPalette.HEART_PINK, alpha))
