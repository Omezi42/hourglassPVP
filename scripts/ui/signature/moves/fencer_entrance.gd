extends SignatureMove
## フェンサーの登場(GameDesign.md 9章):着地すると台座の脇から細剣がひと突き前へ伸び、引き戻しざまに
## 相手の切っ先を払うように弧を描いて構え直し、刃先に白い光がきらりと走る(切っ先は受けるためにもある)。

const LUNGE := 0.14
const PARRY := 0.2
## 鍔の位置(台座の上面の中心から)、構えの刃の長さと突きで伸びる量、構えの向きと払いきった向き(ラジアン)、払いの弧の半径。
const GUARD := Vector2(-34.0, -30.0)
const LENGTH := 40.0
const THRUST := 26.0
const ON_GUARD := -0.35
const PARRIED := -1.25
const SWEEP_R := 52.0
const TOP := 90.0


func top_extent() -> float:
	return TOP * zoom


func impact_at() -> float:
	return CardUnitFx.LAND_DURATION


func duration() -> float:
	return impact_at() + LUNGE + PARRY + FADE


func sound() -> int:
	return SoundBank.Sfx.SIG_FENCER


func draw(item: CanvasItem, t: float) -> void:
	if t < impact_at():
		return
	var ci := item.get_canvas_item()
	var alpha := fade_alpha(t) * minf(phase(t, impact_at(), 0.05) * 2.0, 1.0)
	var lunge := phase(t, impact_at(), LUNGE)
	var reach := THRUST * zoom * sin(lunge * PI)
	var parry := ease(phase(t, impact_at() + LUNGE, PARRY), 0.5)
	var angle := lerpf(ON_GUARD, PARRIED, parry) + sin(parry * PI) * 0.35
	var guard := from + GUARD * zoom + Vector2.from_angle(ON_GUARD) * reach
	if parry > 0.0 and parry < 1.0:
		ShapePaint.arc(
			ci,
			guard,
			SWEEP_R * zoom,
			ON_GUARD,
			angle,
			12,
			Color(UiPalette.IVORY, alpha * 0.5 * (1.0 - parry)),
			3.0,
			true
		)
	DuelPaint.rapier(item, guard, Vector2.from_angle(angle), (LENGTH + reach) * zoom, alpha, zoom)
	var tip := guard + Vector2.from_angle(angle) * (LENGTH + reach) * zoom
	DuelPaint.flash(item, tip, phase(t, impact_at() + LUNGE + PARRY * 0.6, FADE), alpha)
