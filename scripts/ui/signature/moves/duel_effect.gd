extends SignatureMove
## 果たし合いの砂術(GameDesign.md 9章):撃った位置から白い手袋が回りながら弧を描いて相手の駒の足元へぱしりと落ち、
## 駒の前で2本の細剣が左右から振り下ろされて交わり、白い光と火花が散る(打撃。立会人はいらない)。

const THROW := 0.3
const CROSS := 0.16
## 手袋の弧の高さ・回る量(ラジアン)・大きさ、落ちる位置(駒の中心から)、剣の交わる位置。
const ARC := 70.0
const SPIN := 7.0
const GLOVE := 2.0
const LAND := Vector2(-18.0, 30.0)
const CLASH := Vector2(0.0, -8.0)


func impact_at() -> float:
	return THROW + CROSS


func draw(item: CanvasItem, t: float) -> void:
	if targets.is_empty():
		return
	var alpha := fade_alpha(t)
	var target := targets[0]
	var throw := ease(phase(t, 0.0, THROW), 0.8)
	var at := PourPaint.along(from, target + LAND, ARC, throw)
	DuelPaint.glove(item, at, SPIN * throw - SPIN + PI * 0.5, GLOVE, alpha)
	DuelPaint.clash(item, target + CLASH, phase(t, THROW, CROSS), alpha)
	DuelPaint.flash(item, target + CLASH, phase(t, impact_at(), FADE), alpha)
	SignaturePaint.sparks(item, target + CLASH, phase(t, impact_at(), FADE), alpha)
