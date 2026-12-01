extends SignatureMove
## チャンピオンの効果(GameDesign.md 9章):相手の駒を砕くたび、駒の頭上で金の月桂冠が下から葉を付けながら輪になって降り、
## 頭に載ると金の光が弾けて金の輪が広がり、もう一度構える(恵与。次の挑戦者はまだか)。

const GROW := 0.18
const DESCEND := 0.18
## 冠の現れる高さ・載る位置(駒の中心から)、冠の横と縦の半径。
const START := Vector2(0.0, -92.0)
const CROWN := Vector2(0.0, -46.0)
const RADIUS := Vector2(24.0, 9.0)
const TOP := 110.0


func top_extent() -> float:
	return TOP * zoom


func impact_at() -> float:
	return GROW + DESCEND


func draw(item: CanvasItem, t: float) -> void:
	if targets.is_empty():
		return
	var alpha := fade_alpha(t) * minf(phase(t, 0.0, GROW) * 2.0, 1.0)
	var target := targets[0]
	var grown := ease(phase(t, 0.0, GROW), 0.6)
	var down := ease(phase(t, GROW, DESCEND), 2.0)
	var at := target + START.lerp(CROWN, down) * zoom
	DuelPaint.laurel(item, at, RADIUS * zoom, grown, alpha)
	var after := phase(t, impact_at(), FADE)
	DuelPaint.flash(item, at + Vector2(0.0, -RADIUS.y * zoom), after, alpha)
	SignaturePaint.boon_ring(item, target, after, alpha)
