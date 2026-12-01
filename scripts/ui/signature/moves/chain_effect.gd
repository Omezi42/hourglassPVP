extends SignatureMove
## チェインの設置(GameDesign.md 9章):駒から鉄の鎖が弧を描いて相手の駒へ伸び、届いた鎖が駒の胴に巻きついて締まり、
## 手前に真鍮の錠前がかちりと閉まる(払拭。落ちかけた一粒が宙で止まった)。

const REACH := 0.3
const WRAP := 0.26
const SNAP := 0.1
## 鎖の弧の高さ、巻きつく輪の中心(駒の中心から)。
const ARC := 46.0
const BODY := Vector2(0.0, 6.0)


func impact_at() -> float:
	return REACH + WRAP + SNAP


func draw(item: CanvasItem, t: float) -> void:
	if targets.is_empty():
		return
	var alpha := fade_alpha(t)
	var target := targets[0]
	var reach := ease(phase(t, 0.0, REACH), 0.6)
	var wrap := phase(t, REACH, WRAP + SNAP)
	SealPaint.chain(item, from, target, ARC, reach * (1.0 - wrap), alpha, zoom)
	SealPaint.wrap(item, target + BODY, wrap, alpha)
	SignaturePaint.drain_ring(item, target, phase(t, impact_at(), FADE), alpha)
