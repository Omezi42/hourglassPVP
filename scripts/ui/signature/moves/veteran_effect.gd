extends SignatureMove
## ベテランの効果(GameDesign.md 9章):戦闘を生き残るたび、駒の頭上から紅白の綬の金の星章が揺れながら降りてきて
## 胸に留まり、きらりと光って金の輪が広がる(恵与。古傷の数だけ器が厚い)。

const DROP := 0.3
const PIN := 0.1
## 降り始めの高さと留まる位置(駒の中心から)、揺れの振れ幅、綬の長さと半分の幅、星の半径。
const START := -96.0
const CHEST := Vector2(0.0, -4.0)
const SWAY := 0.45
const RIBBON := 14.0
const RIBBON_HALF := 5.0
const STAR := 9.0
const TOP := 110.0


func top_extent() -> float:
	return TOP * zoom


func impact_at() -> float:
	return DROP + PIN


func draw(item: CanvasItem, t: float) -> void:
	if targets.is_empty():
		return
	var alpha := fade_alpha(t) * minf(phase(t, 0.0, DROP * 0.4) * 2.0, 1.0)
	var target := targets[0]
	var drop := ease(phase(t, 0.0, DROP), 0.6)
	var pin := target + CHEST * zoom
	var top := pin + Vector2(0.0, (START - RIBBON) * zoom * (1.0 - drop) - RIBBON * zoom)
	var sway := sin(drop * TAU * 1.5) * SWAY * (1.0 - phase(t, DROP * 0.5, DROP * 0.5 + PIN))
	_medal(item, top, sway, alpha)
	var after := phase(t, impact_at(), FADE)
	var star_at := top + Vector2.from_angle(PI * 0.5 + sway) * (RIBBON + STAR) * zoom
	DuelPaint.flash(item, star_at, after, alpha)
	SignaturePaint.boon_ring(item, target, after, alpha)


## 紅白の綬と金の星章。`top` は綬の上端、`sway` は振れの角度。
func _medal(item: CanvasItem, top: Vector2, sway: float, alpha: float) -> void:
	if alpha <= 0.0:
		return
	var ci := item.get_canvas_item()
	var down := Vector2.from_angle(PI * 0.5 + sway)
	var across := down.orthogonal() * RIBBON_HALF * zoom
	var bottom := top + down * RIBBON * zoom
	var band := PackedVector2Array([top - across, top + across, bottom + across, bottom - across])
	var edge := PackedVector2Array(band)
	edge.append(band[0])
	ShapePaint.polyline(ci, edge, Color(UiPalette.INK_950, alpha), 2.4, true)
	ShapePaint.convex_polygon(ci, band, Color(UiPalette.DUEL_CRIMSON, alpha))
	var stripe := PackedVector2Array([top, bottom])
	ShapePaint.polyline(ci, stripe, Color(UiPalette.IVORY, alpha), RIBBON_HALF * zoom * 0.7, false)
	var star_at := bottom + down * STAR * zoom
	var points := PackedVector2Array()
	for i in range(10):
		var a := -PI * 0.5 + sway + PI * float(i) / 5.0
		points.append(star_at + Vector2.from_angle(a) * STAR * zoom * (1.0 if i % 2 == 0 else 0.48))
	var rim := PackedVector2Array(points)
	rim.append(points[0])
	ShapePaint.polyline(ci, rim, Color(UiPalette.INK_950, alpha), 3.0, true)
	ShapePaint.colored_polygon(ci, points, Color(UiPalette.GOLD, alpha))
	ShapePaint.circle(ci, star_at, STAR * zoom * 0.32, Color(UiPalette.DUEL_CRIMSON, alpha))
