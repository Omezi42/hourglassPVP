extends SignatureMove
## ピックポケットの余砂(GameDesign.md 9章):砕けた駒の位置から相手の側へ光の筋がすっと伸び、先で裏向きの札を1枚すり取って
## 引き戻すと、札は青白い写しに変わって弧を描き自分の器へ滑り込む(静止。倒れながらも手だけは懐に伸びていた)。

const REACH := 0.14
const SNATCH := 0.18
const SLIP := 0.24
## 光の筋の長さ、器への弧の高さ、すり取った札の揺れ(ラジアン)。
const DISTANCE := 90.0
const ARC := 44.0
const WOBBLE := 0.4


func impact_at() -> float:
	return REACH + SNATCH + SLIP


func draw(item: CanvasItem, t: float) -> void:
	if targets.is_empty():
		return
	var alpha := fade_alpha(t)
	var own := targets[0]
	var far := from + PeekPaint.toward_foe(from, own) * DISTANCE * zoom
	var reach := ease(phase(t, 0.0, REACH), 0.5)
	var back := ease(phase(t, REACH, SNATCH), 0.6)
	PeekPaint.beam(item, from, far.lerp(from, back), reach, alpha * (1.0 - back * 0.5))
	if reach < 1.0:
		return
	var slip := ease(phase(t, REACH + SNATCH, SLIP), 1.6)
	if slip <= 0.0:
		PeekPaint.card(item, far.lerp(from, back), sin(back * PI) * WOBBLE, alpha, false, zoom)
	elif t < impact_at():
		PeekPaint.card(
			item, PourPaint.along(from, own, ARC, slip), slip * WOBBLE, alpha, true, zoom
		)
	SignaturePaint.pulse_ring(item, own, phase(t, impact_at(), FADE), alpha)
