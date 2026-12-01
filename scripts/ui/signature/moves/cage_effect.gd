extends SignatureMove
## ケージの設置(GameDesign.md 9章):相手の駒の頭上に真鍮の丸屋根の鳥籠が現れ、駒へすとんと降りて被さり、
## 小さく弾んで格子が閉じ、吊り輪の下で金の鍵が揺れる(払拭。檻の鍵は檻が持っている)。

const APPEAR := 0.16
const DROP := 0.22
const SETTLE := 0.16
## 籠の半幅と丸屋根の高さ、降り始めの高さ(駒の中心から)、籠の床の位置、格子の本数と太さ、弾む量。
const HALF := 34.0
const DOME := 46.0
const START := -110.0
const FLOOR := 26.0
const BARS := 7
const WIRE := 2.4
const BOUNCE := 6.0
const SEGMENTS := 20
const TOP := 140.0


func top_extent() -> float:
	return TOP * zoom


func impact_at() -> float:
	return APPEAR + DROP


func duration() -> float:
	return impact_at() + SETTLE + FADE


func draw(item: CanvasItem, t: float) -> void:
	if targets.is_empty():
		return
	var alpha := fade_alpha(t) * minf(phase(t, 0.0, APPEAR) * 1.6, 1.0)
	var target := targets[0]
	var drop := ease(phase(t, APPEAR, DROP), 2.2)
	var settle := phase(t, impact_at(), SETTLE)
	var floor_y := lerpf(START, FLOOR, drop) - BOUNCE * sin(settle * PI) * (1.0 - settle)
	_cage(item, target + Vector2(0.0, floor_y), alpha, t)
	SignaturePaint.drain_ring(item, target, phase(t, impact_at(), FADE), alpha)


## 鳥籠。`base` は床の中心。格子・丸屋根の縁・床の輪・吊り輪と、中に揺れる金の鍵。
func _cage(item: CanvasItem, base: Vector2, alpha: float, t: float) -> void:
	if alpha <= 0.0:
		return
	var ci := item.get_canvas_item()
	var rim := PackedVector2Array()
	for i in range(SEGMENTS + 1):
		var a := PI + PI * float(i) / float(SEGMENTS)
		rim.append(base + Vector2(cos(a) * HALF, sin(a) * DOME))
	var sway := sin(t * 14.0) * 0.25
	var hook := base - Vector2(0.0, DOME)
	var key := hook + Vector2(sin(sway), cos(sway)) * DOME * 0.55
	item.draw_line(hook, key, Color(UiPalette.SEAL_BRASS, alpha), 1.4)
	SealPaint.padlock(item, key + Vector2(0.0, 8.0), 1.0, alpha, 0.6)
	for i in range(BARS):
		var u := (float(i) + 0.5) / float(BARS) * 2.0 - 1.0
		var top := base + Vector2(u * HALF, -DOME * sqrt(maxf(1.0 - u * u, 0.0)))
		var bar := PackedVector2Array([base + Vector2(u * HALF, 0.0), top])
		ShapePaint.polyline(ci, bar, Color(UiPalette.INK_950, alpha), WIRE + 1.6, true)
		ShapePaint.polyline(ci, bar, Color(UiPalette.SEAL_BRASS, alpha), WIRE, true)
	ShapePaint.polyline(ci, rim, Color(UiPalette.INK_950, alpha), WIRE + 2.6, true)
	ShapePaint.polyline(ci, rim, Color(UiPalette.SEAL_BRASS, alpha), WIRE + 1.0, true)
	var floor_line := PackedVector2Array(
		[base - Vector2(HALF + 4.0, 0.0), base + Vector2(HALF + 4.0, 0.0)]
	)
	ShapePaint.polyline(ci, floor_line, Color(UiPalette.INK_950, alpha), WIRE + 5.0, true)
	ShapePaint.polyline(ci, floor_line, Color(UiPalette.SEAL_BRASS, alpha), WIRE + 3.0, true)
	ShapePaint.arc(
		ci,
		hook - Vector2(0.0, 5.0),
		5.0,
		0.0,
		TAU,
		12,
		Color(UiPalette.SEAL_BRASS, alpha),
		2.0,
		true
	)
