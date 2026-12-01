extends SignatureMove
## 籠手の砂術(GameDesign.md 9章):撃った位置から指を開いた鋼の籠手が弧を描いて味方の駒の頭上へ飛び、
## ぎゅっと拳を握り込むと、拳が駒へ押し下がって金の輪が広がる(恵与。拳を握るのは一度でいい)。

const FLY := 0.28
const CLENCH := 0.14
## 弧の高さ、籠手の止まる位置(駒の中心から)と大きさ、握った後に押し下がる量。
const ARC := 56.0
const HOVER := Vector2(0.0, -48.0)
const SIZE := 2.2
const PRESS := 10.0


func impact_at() -> float:
	return FLY + CLENCH


func draw(item: CanvasItem, t: float) -> void:
	if targets.is_empty():
		return
	var alpha := fade_alpha(t)
	var target := targets[0]
	var hover := target + HOVER * zoom
	var at := PourPaint.along(from, hover, ARC, ease(phase(t, 0.0, FLY), 0.7))
	var press := ease(phase(t, impact_at(), FADE), 0.4)
	at.y += PRESS * press
	var clench := ease(phase(t, FLY, CLENCH), 0.5)
	DuelPaint.gauntlet(item, at, clench, SIZE, alpha)
	SignaturePaint.boon_ring(item, target, phase(t, impact_at(), FADE), alpha)
