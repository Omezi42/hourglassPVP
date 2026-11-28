extends SignatureMove
## パラレル(GameDesign.md 9章):空き枠の上で銀の縁の鏡2枚が蝶番を上にして合わせ鏡に開き、間を光の筋が左右へ
## 折り返しながら降りて空き枠へ届き、金色の輪が広がる(恵与。写しの数だけ繰り返す。鏡の向こうにも同じ陣が並んだ)。

const OPEN := 0.18
const BOUNCE := 0.36
## 蝶番の高さ(空き枠の中心から)、鏡の半分の大きさ、開いた角度、光の折り返しの数と、鏡の下の端での左右の幅。
const HINGE := 92.0
const PANE := Vector2(7.0, 30.0)
const SPREAD := 0.55
const LEGS := 5
const BEAM := 3.0


func impact_at() -> float:
	return OPEN + BOUNCE


func draw(item: CanvasItem, t: float) -> void:
	if targets.is_empty():
		return
	var alpha := fade_alpha(t) * minf(phase(t, 0.0, OPEN) * 2.0, 1.0)
	var target := targets[0]
	var hinge := target - Vector2(0.0, HINGE)
	var spread := SPREAD * ease(phase(t, 0.0, OPEN), 0.4)
	var path := _path(hinge, target, spread)
	var drawn := ease(phase(t, OPEN, BOUNCE), 0.9)
	var pane_alpha := alpha * (1.0 - phase(t, impact_at(), FADE))
	for k in range(2):
		var side := -1.0 if k == 0 else 1.0
		var tilt := side * spread
		var center := hinge + Vector2(0.0, PANE.y).rotated(-tilt)
		MirrorPaint.pane(item, center, PANE, pane_alpha, -1.0, -tilt)
	_beam(item, path, drawn, alpha)
	SignaturePaint.boon_ring(item, target, phase(t, impact_at(), FADE), alpha)


## 鏡の内側を左右へ折り返して空き枠へ降りる光の道。
func _path(hinge: Vector2, target: Vector2, spread: float) -> PackedVector2Array:
	var points := PackedVector2Array()
	for i in range(LEGS):
		var depth := (float(i) + 0.5) / float(LEGS) * PANE.y * 2.0
		var side := -1.0 if i % 2 == 0 else 1.0
		points.append(hinge + Vector2(side * sin(spread) * depth * 0.8, depth))
	points.append(target)
	return points


func _beam(item: CanvasItem, path: PackedVector2Array, drawn: float, alpha: float) -> void:
	if alpha <= 0.0 or drawn <= 0.0:
		return
	var ci := item.get_canvas_item()
	var legs := path.size() - 1
	var reach := drawn * float(legs)
	var tip := path[0]
	for i in range(legs):
		var leg := clampf(reach - float(i), 0.0, 1.0)
		if leg <= 0.0:
			break
		tip = path[i].lerp(path[i + 1], leg)
		item.draw_line(path[i], tip, Color(SignaturePaint.BOON, alpha * 0.45), BEAM * 2.4)
		item.draw_line(path[i], tip, Color(UiPalette.IVORY, alpha), BEAM)
	ShapePaint.circle(ci, tip, BEAM * 2.0, Color(SignaturePaint.BOON, alpha))
