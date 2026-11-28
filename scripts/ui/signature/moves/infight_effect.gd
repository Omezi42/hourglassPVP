extends SignatureMove
## 同士討ち(GameDesign.md 9章):相手の駒の頭上の左右に、上から紅い操り糸で吊られた2本の剣が現れ、糸に引かれて振り下ろされ、
## 駒の上で交差して打ち合うと火花が散る(打撃。隣の器が敵に見えた)。

const APPEAR := 0.14
const SWING := 0.26
## 剣の握り(対象の中心から)と剣の長さ・幅、振りかぶった向きと交差した向き(真上からの傾き)、糸の吊り元、打ち合う点。
const GRIP := Vector2(22.0, -14.0)
const BLADE := 40.0
const BLADE_W := 4.2
const HILT := 10.0
const RAISED := -0.9
const CROSSED := 0.6
const HANG := Vector2(30.0, -100.0)
const CLASH := Vector2(0.0, -36.0)
const TOP := 100.0


func top_extent() -> float:
	return TOP


func impact_at() -> float:
	return APPEAR + SWING


func draw(item: CanvasItem, t: float) -> void:
	if targets.is_empty():
		return
	var alpha := fade_alpha(t) * minf(phase(t, 0.0, APPEAR) * 1.5, 1.0)
	var target := targets[0]
	var swing := ease(phase(t, APPEAR, SWING), 2.2)
	var drop := ease(phase(t, 0.0, APPEAR), 0.5)
	var lingering := alpha * (1.0 - phase(t, impact_at(), FADE))
	for k in range(2):
		var sx := -1.0 if k == 0 else 1.0
		var grip := target + Vector2(sx * GRIP.x, GRIP.y - 16.0 * (1.0 - drop))
		var angle := -PI * 0.5 - sx * lerpf(RAISED, CROSSED, swing)
		TurncoatPaint.cord(item, target + Vector2(sx * HANG.x, HANG.y), grip, -6.0, 1.0, lingering)
		_sword(item, grip, angle, k == 0, alpha)
	SignaturePaint.sparks(item, target + CLASH, phase(t, impact_at(), FADE), alpha)


## 鋼の刃と、鍔・紅い柄の剣。`angle` は柄から切っ先への向き。
func _sword(item: CanvasItem, grip: Vector2, angle: float, red: bool, alpha: float) -> void:
	if alpha <= 0.0:
		return
	var ci := item.get_canvas_item()
	var axis := Vector2.from_angle(angle)
	var side := Vector2(-axis.y, axis.x)
	var tip := grip + axis * BLADE
	var blade := PackedVector2Array(
		[
			grip + side * BLADE_W * 0.5,
			tip - axis * 6.0 + side * BLADE_W * 0.5,
			tip,
			tip - axis * 6.0 - side * BLADE_W * 0.5,
			grip - side * BLADE_W * 0.5
		]
	)
	ShapePaint.convex_polygon(
		ci, ForesightPaint.grown(blade, grip.lerp(tip, 0.5), 1.8), Color(UiPalette.INK_950, alpha)
	)
	ShapePaint.convex_polygon(ci, blade, Color(UiPalette.STEEL, alpha))
	item.draw_line(grip + axis * 3.0, tip - axis * 5.0, Color(UiPalette.IVORY, alpha * 0.8), 1.2)
	var guard := PackedVector2Array([grip - side * 8.0, grip + side * 8.0])
	ShapePaint.polyline(ci, guard, Color(UiPalette.INK_950, alpha), 5.4, true)
	ShapePaint.polyline(ci, guard, Color(UiPalette.KINTSUGI, alpha), 3.4, true)
	var hilt := PackedVector2Array([grip, grip - axis * HILT])
	ShapePaint.polyline(ci, hilt, Color(UiPalette.INK_950, alpha), 6.0, true)
	ShapePaint.polyline(
		ci, hilt, Color(UiPalette.TURN_CORD if red else UiPalette.NIGHT_VEIL, alpha), 4.0, true
	)
	ShapePaint.circle(ci, grip - axis * (HILT + 2.0), 3.4, Color(UiPalette.INK_950, alpha))
	ShapePaint.circle(ci, grip - axis * (HILT + 2.0), 2.4, Color(UiPalette.KINTSUGI, alpha))
