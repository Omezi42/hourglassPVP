extends SignatureMove
## フロストの砂術(GameDesign.md 9章):撃った位置から白い息がふうっと流れて相手の駒へ届き、駒の周りに細い霜の棘が
## 輪になって伸び、白く凍りつく(砂を戻す効果は払拭・静止を与える効果は恵与の輪。吐いた息まで白く固まる)。

const BLOW := 0.32
const RIME := 0.2
## 息の塊の数・大きさと弧の高さ、霜の棘の本数・長さ、棘の輪の半径。
const PUFFS := 6
const PUFF := 9.0
const ARC := 30.0
const SPIKES := 12
const SPIKE := 13.0
const RING := Vector2(26.0, 14.0)


func impact_at() -> float:
	return BLOW + RIME


func draw(item: CanvasItem, t: float) -> void:
	if targets.is_empty():
		return
	var ci := item.get_canvas_item()
	var alpha := fade_alpha(t)
	var target := targets[0]
	var blow := phase(t, 0.0, BLOW)
	for i in range(PUFFS):
		var s := clampf(blow * 1.4 - float(i) * 0.07, 0.0, 1.0)
		if s <= 0.0 or s >= 1.0:
			continue
		var at := PourPaint.along(from, target, ARC, ease(s, 0.7))
		at += Vector2(0.0, (SignaturePaint.jitter(i, 31) - 0.5) * 12.0)
		var r := PUFF * (0.6 + s * 0.7)
		ShapePaint.circle(ci, at, r, Color(UiPalette.FROST_BREATH, alpha * 0.55 * (1.0 - s * 0.5)))
	var rime := ease(phase(t, BLOW, RIME), 0.5)
	if rime > 0.0:
		for i in range(SPIKES):
			var a := TAU * float(i) / float(SPIKES)
			var base := target + Vector2(cos(a) * RING.x, sin(a) * RING.y)
			var dir := Vector2(cos(a), sin(a) * 0.6).normalized()
			var tip := base + dir * SPIKE * rime * (0.7 + 0.5 * SignaturePaint.jitter(i, 32))
			var side := dir.orthogonal() * 2.6
			ShapePaint.convex_polygon(
				ci,
				PackedVector2Array([base + side, base - side, tip]),
				Color(SignaturePaint.ICE, alpha)
			)
		ShapePaint.arc(
			ci,
			target,
			RING.x,
			0.0,
			TAU,
			28,
			Color(UiPalette.FROST_BREATH, alpha * 0.6 * rime),
			2.0,
			true
		)
	var ring := phase(t, impact_at(), FADE)
	if style == CardEnums.EffectVisualStyle.DRAIN:
		SignaturePaint.drain_ring(item, target, ring, alpha)
	else:
		SignaturePaint.boon_ring(item, target, ring, alpha)
