extends SignatureMove
## ミミックの設置(GameDesign.md 9章):駒の頭上に鉄の帯の宝箱が現れて蓋を2度ばくんと鳴らし、牙の並ぶ口から
## 紅い舌が相手の駒へ伸びて舐め取ると、舌が巻き戻って水色の輪が広がる(反転。形は写せても刻は写らない)。

const APPEAR := 0.12
const CHOMP := 0.24
const LICK := 0.26
## 宝箱の中心(駒の中心から)と胴の半分の大きさ、蓋の開く角度、舌の太さと弧の高さ。
const CHEST := Vector2(0.0, -80.0)
const BODY := Vector2(25.0, 11.0)
const LID_OPEN := 0.7
const CHOMPS := 2.0
const TONGUE := 6.5
const ARC := 30.0
const TEETH := 4
const TOP := 108.0


func top_extent() -> float:
	return TOP * zoom


func impact_at() -> float:
	return APPEAR + CHOMP + LICK


func draw(item: CanvasItem, t: float) -> void:
	if targets.is_empty():
		return
	var alpha := fade_alpha(t) * minf(phase(t, 0.0, APPEAR) * 1.5, 1.0)
	var center := from + CHEST * zoom
	var chomp := phase(t, APPEAR, CHOMP)
	var open := absf(sin(chomp * PI * CHOMPS)) if chomp < 1.0 else 1.0
	if t < APPEAR:
		open = 0.0
	var mouth := center + Vector2(0.0, -BODY.y - 2.0) * zoom
	var reach := ease(phase(t, APPEAR + CHOMP, LICK), 0.6)
	reach *= 1.0 - ease(phase(t, impact_at(), FADE), 2.0)
	_tongue(item, mouth, targets[0], reach, alpha)
	_chest(item, center, open, zoom, alpha)
	MirrorPaint.spin_ring(item, targets[0], phase(t, impact_at(), FADE), alpha)


func _tongue(item: CanvasItem, a: Vector2, b: Vector2, reach: float, alpha: float) -> void:
	if alpha <= 0.0 or reach <= 0.0:
		return
	var points := PackedVector2Array()
	for i in range(17):
		points.append(PourPaint.along(a, b, ARC, reach * float(i) / 16.0))
	var ci := item.get_canvas_item()
	ShapePaint.polyline(ci, points, Color(UiPalette.INK_950, alpha), TONGUE + 2.6, true)
	ShapePaint.polyline(ci, points, Color(UiPalette.CHEST_TONGUE, alpha), TONGUE, true)
	var tip := points[points.size() - 1]
	ShapePaint.circle(ci, tip, TONGUE * 0.8 + 1.3, Color(UiPalette.INK_950, alpha))
	ShapePaint.circle(ci, tip, TONGUE * 0.8, Color(UiPalette.CHEST_TONGUE, alpha))


## 宝箱。`open`(0→1)で蓋が後ろの蝶番を軸に持ち上がり、暗い口と牙と黄色い目がのぞく。
func _chest(item: CanvasItem, center: Vector2, open: float, size: float, alpha: float) -> void:
	if alpha <= 0.0:
		return
	var ci := item.get_canvas_item()
	var half := BODY * size
	var top := center.y - half.y
	var hinge := Vector2(center.x + half.x, top)
	var angle := LID_OPEN * open
	var lid := PackedVector2Array()
	for i in range(13):
		var a := PI + PI * float(i) / 12.0
		var v := Vector2(cos(a) * half.x, sin(a) * half.y * 1.1) + Vector2(-half.x, 0.0)
		lid.append(hinge + v.rotated(angle))
	if open > 0.05:
		var maw := PackedVector2Array([hinge, lid[0], Vector2(center.x - half.x, top)])
		ShapePaint.convex_polygon(ci, maw, Color(UiPalette.INK_950, alpha))
		for k in range(2):
			var eye := center + Vector2((k * 2 - 1) * half.x * 0.4, -half.y - 3.0 * open)
			ShapePaint.circle(ci, eye, 1.8 * size, Color(UiPalette.KINTSUGI, alpha * open))
		for k in range(TEETH):
			var x := center.x - half.x + (float(k) + 0.5) * half.x * 2.0 / float(TEETH)
			var tooth := PackedVector2Array(
				[
					Vector2(x - 2.2 * size, top),
					Vector2(x + 2.2 * size, top),
					Vector2(x, top - 4.0 * size * open)
				]
			)
			ShapePaint.convex_polygon(ci, tooth, Color(UiPalette.IVORY, alpha))
	var lid_mid := hinge + Vector2(-half.x, -half.y * 0.5).rotated(angle)
	ShapePaint.convex_polygon(
		ci, ForesightPaint.grown(lid, lid_mid, 1.6), Color(UiPalette.INK_950, alpha)
	)
	ShapePaint.convex_polygon(ci, lid, Color(UiPalette.OAK, alpha))
	var body := Rect2(center - half, half * 2.0)
	item.draw_rect(body.grow(1.6), Color(UiPalette.INK_950, alpha))
	item.draw_rect(body, Color(UiPalette.OAK, alpha))
	for k in range(2):
		var band_x := center.x + (k * 2 - 1) * half.x * 0.55
		item.draw_line(
			Vector2(band_x, body.position.y),
			Vector2(band_x, body.end.y),
			Color(UiPalette.STEEL, alpha),
			2.4 * size
		)
	var lock := Rect2(center - Vector2(3.0, 4.0) * size, Vector2(6.0, 7.0) * size)
	item.draw_rect(lock, Color(UiPalette.KINTSUGI, alpha))
