extends SignatureMove
## ナイトの効果(GameDesign.md 9章):相手の駒を砕くたび、騎士から金の縁の紺の盾が弧を描いて自分のHPの器へ飛び、
## 器の前で止まると盾の内側から白い光があふれ、金の輪が広がる(恵与。盾の内側で傷が閉じていく)。

const FLY := 0.32
const SETTLE := 0.1
## 弧の高さ、盾の大きさ(飛び立ち→止まり)、止まる位置(器の中心から)、あふれる光の半径。
const ARC := 60.0
const HALF := Vector2(14.0, 17.0)
const GROW := 1.35
const HOLD := Vector2(0.0, -6.0)
const GLOW := 30.0


func impact_at() -> float:
	return FLY + SETTLE


func draw(item: CanvasItem, t: float) -> void:
	if targets.is_empty():
		return
	var ci := item.get_canvas_item()
	var alpha := fade_alpha(t)
	var target := targets[0]
	var fly := ease(phase(t, 0.0, FLY), 0.7)
	var at := PourPaint.along(from, target + HOLD, ARC, fly)
	var settle := back_out(phase(t, FLY, SETTLE))
	var half := HALF * lerpf(1.0, GROW, settle)
	var after := phase(t, impact_at(), FADE)
	if after > 0.0:
		ShapePaint.circle(
			ci, at, GLOW * ease(after, 0.4), Color(UiPalette.IVORY, alpha * 0.4 * (1.0 - after))
		)
	DuelPaint.shield(item, at, half, UiPalette.KNIGHT_BLUE, alpha)
	var chevron := PackedVector2Array(
		[
			at + Vector2(-half.x * 0.7, half.y * 0.25),
			at + Vector2(0.0, -half.y * 0.25),
			at + Vector2(half.x * 0.7, half.y * 0.25),
		]
	)
	ShapePaint.polyline(ci, chevron, Color(UiPalette.STEEL, alpha), 3.0, true)
	SignaturePaint.boon_ring(item, target, after, alpha)
