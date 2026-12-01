extends SignatureMove
## シャッターの設置(GameDesign.md 9章):駒から白いひびがジグザグに盤を走って静止した相手の駒それぞれへ届き、駒が
## 氷のようにぴしりと割れて、水色の破片が四方へ飛び散る(打撃。凍ったものは一番よく割れる)。

const RUN := 0.3
const CRACK := 0.08
## ひびの折れ回数と振れ幅、破片の数・大きさ・飛ぶ遠さ・落ちる重さ。
const KINKS := 7
const KINK := 9.0
const SHARDS := 9
const SHARD := 6.0
const FLING := 46.0
const GRAVITY := 60.0


func impact_at() -> float:
	return RUN + CRACK


func draw(item: CanvasItem, t: float) -> void:
	if targets.is_empty():
		return
	var ci := item.get_canvas_item()
	var alpha := fade_alpha(t)
	var run := ease(phase(t, 0.0, RUN), 0.7)
	for k in range(targets.size()):
		var target := targets[k]
		var points := PackedVector2Array()
		var shown := int(ceil(run * float(KINKS)))
		for i in range(shown + 1):
			var s := minf(float(i) / float(KINKS), run)
			var at := from.lerp(target, s)
			if i > 0 and i < KINKS:
				at += (
					(target - from).orthogonal().normalized()
					* KINK
					* (SignaturePaint.jitter(i + k * 11, 41) - 0.5)
					* 2.0
				)
			points.append(at)
		var fade := 1.0 - phase(t, impact_at(), FADE)
		ShapePaint.polyline(ci, points, Color(SignaturePaint.WATER, alpha * fade * 0.6), 4.0, true)
		ShapePaint.polyline(ci, points, Color(UiPalette.FROST_BREATH, alpha * fade), 1.8, true)
		_burst(item, target, phase(t, impact_at(), FADE + 0.1), alpha, k)
		SignaturePaint.sparks(item, target, phase(t, impact_at(), FADE), alpha)


## 割れた駒から飛び散る水色の破片。`progress` は0→1で弧を描いて落ちながら薄れる。
func _burst(item: CanvasItem, center: Vector2, progress: float, alpha: float, salt: int) -> void:
	if progress <= 0.0 or progress >= 1.0:
		return
	var ci := item.get_canvas_item()
	for i in range(SHARDS):
		var a := TAU * (float(i) + SignaturePaint.jitter(i + salt * 13, 42) * 0.6) / float(SHARDS)
		var at := (
			center
			+ Vector2.from_angle(a) * FLING * ease(progress, 0.4)
			+ Vector2(0.0, GRAVITY * progress * progress)
		)
		var spin := a + progress * 6.0
		var size := SHARD * (0.7 + SignaturePaint.jitter(i + salt * 13, 43) * 0.6)
		var tri := PackedVector2Array(
			[
				at + Vector2.from_angle(spin) * size,
				at + Vector2.from_angle(spin + 2.3) * size * 0.6,
				at + Vector2.from_angle(spin + 3.9) * size * 0.7
			]
		)
		ShapePaint.convex_polygon(ci, tri, Color(SignaturePaint.ICE, alpha * (1.0 - progress)))
