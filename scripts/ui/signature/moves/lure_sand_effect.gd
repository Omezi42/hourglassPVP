extends SignatureMove
## 誘い砂(GameDesign.md 9章):撃った位置に紅いU字の磁石が口を相手へ向けて現れ、引き寄せる波の弧が3つ相手の駒へ寄せていく。
## 駒の砂粒が磁石のほうへ浮きかけたところで紅い操り糸が駒に巻きつき、相手の色の小旗が立つ(反転。夕方には帰す。それまでは借りる)。

const APPEAR := 0.12
const PULL := 0.34
const WAVE_LAG := 0.08
const WAVES := 3
const CINCH := 0.14
const RAISE := 0.14
## 磁石の腕の長さ・幅・腕の間、波の弧の大きさと開き、浮きかける砂粒の数と高さ。
const ARM := 15.0
const ARM_W := 6.0
const GAP := 7.0
const WAVE_R := 16.0
const WAVE_SPREAD := 0.8
const GRAINS := 5
const GRAIN_LIFT := 14.0


func impact_at() -> float:
	return APPEAR + PULL + WAVE_LAG * float(WAVES - 1) + CINCH + RAISE


func draw(item: CanvasItem, t: float) -> void:
	if targets.is_empty():
		return
	var alpha := fade_alpha(t) * minf(phase(t, 0.0, APPEAR) * 1.5, 1.0)
	var target := targets[0]
	var lingering := alpha * (1.0 - phase(t, impact_at(), FADE))
	var aim := (target - from).normalized()
	_magnet(item, from, aim, lingering)
	var ci := item.get_canvas_item()
	for k in range(WAVES):
		var s := phase(t, APPEAR + WAVE_LAG * float(k), PULL)
		if s <= 0.0 or s >= 1.0:
			continue
		var at := from.lerp(target, 0.25 + 0.75 * ease(s, 0.7))
		var radius := WAVE_R * (1.0 - 0.4 * s)
		var angle := (-aim).angle()
		var color := Color(UiPalette.TURN_CORD, lingering * (1.0 - s * 0.5))
		ShapePaint.arc(
			ci,
			at - aim * radius,
			radius,
			angle - WAVE_SPREAD,
			angle + WAVE_SPREAD,
			12,
			color,
			2.6,
			true
		)
	var drawn := APPEAR + PULL + WAVE_LAG * float(WAVES - 1)
	var lift := phase(t, APPEAR + PULL * 0.5, PULL)
	for i in range(GRAINS):
		var spread := (float(i) - float(GRAINS - 1) * 0.5) * 6.0
		var at := (
			target
			+ Vector2(spread, -GRAIN_LIFT * lift * (0.6 + 0.4 * SignaturePaint.jitter(i, 71)))
		)
		at -= aim * 10.0 * lift
		ShapePaint.circle(ci, at, 2.2, Color(UiPalette.SAND, lingering * lift))
	TurncoatPaint.noose(item, target, phase(t, drawn, CINCH), lingering)
	TurncoatPaint.plant(item, target, phase(t, drawn + CINCH, RAISE), lingering, t)
	SignaturePaint.pulse_ring(item, target, phase(t, impact_at(), FADE), alpha)


## U字の磁石。口(鋼の先)を `aim` へ向ける。
func _magnet(item: CanvasItem, at: Vector2, aim: Vector2, alpha: float) -> void:
	if alpha <= 0.0:
		return
	var ci := item.get_canvas_item()
	var side := Vector2(-aim.y, aim.x)
	var bend := PackedVector2Array()
	for i in range(13):
		var a := PI * 0.5 + PI * float(i) / 12.0
		bend.append(at + (aim * cos(a) + side * sin(a)) * GAP)
	for k in range(2):
		var sx := -1.0 if k == 0 else 1.0
		var root := at + side * GAP * sx
		var arm := PackedVector2Array([root, root + aim * ARM])
		var steel := PackedVector2Array([root + aim * ARM * 0.62, root + aim * ARM])
		ShapePaint.polyline(ci, arm, Color(UiPalette.INK_950, alpha), ARM_W + 2.6, true)
		ShapePaint.polyline(ci, arm, Color(UiPalette.TURN_CORD, alpha), ARM_W, true)
		ShapePaint.polyline(ci, steel, Color(UiPalette.STEEL, alpha), ARM_W, true)
	ShapePaint.polyline(ci, bend, Color(UiPalette.INK_950, alpha), ARM_W + 2.6, true)
	ShapePaint.polyline(ci, bend, Color(UiPalette.TURN_CORD, alpha), ARM_W, true)
