extends SignatureMove
## 写し砂(GameDesign.md 9章):撃った位置から柄の付いた銀の判子が弧を描いて空き枠の上へ飛び、どんと押すと
## 砂色の砂時計の印が残って、判子が持ち上がり金色の輪が広がる(恵与。同じ形の器には同じ刻が落ちるとは限らない)。

const FLY := 0.34
const PRESS := 0.12
const LIFT := 0.22
## 判子が空き枠の上で構える高さ、飛ぶ弧の高さ、判子の台の半分の大きさと柄の長さ・握りの半径。
const HOVER := 60.0
const ARC := 60.0
const BASE := Vector2(24.0, 8.0)
const HANDLE := 22.0
const KNOB := 9.0
const MARK := 22.0


func impact_at() -> float:
	return FLY + PRESS


func duration() -> float:
	return impact_at() + LIFT


func draw(item: CanvasItem, t: float) -> void:
	if targets.is_empty():
		return
	var alpha := fade_alpha(t)
	var target := targets[0]
	var over_slot := target - Vector2(0.0, HOVER)
	var mark := phase(t, impact_at(), PRESS)
	MirrorPaint.ghost(item, target, MARK, Color(SignaturePaint.SAND, 0.85), alpha * mark)
	var at := PourPaint.along(from, over_slot, ARC, ease(phase(t, 0.0, FLY), 0.7))
	if t >= FLY:
		var press := ease(phase(t, FLY, PRESS), 2.4)
		var rise := ease(phase(t, impact_at(), LIFT), 0.5)
		at = over_slot + Vector2(0.0, (HOVER - MARK) * (press - rise))
	_stamp(item, at, alpha * minf(phase(t, 0.0, FLY * 0.3) * 2.0, 1.0))
	SignaturePaint.boon_ring(item, target, phase(t, impact_at(), LIFT), alpha)


## 判子。`at` は台の下の面の中心。
func _stamp(item: CanvasItem, at: Vector2, alpha: float) -> void:
	if alpha <= 0.0:
		return
	var ci := item.get_canvas_item()
	var base := Rect2(at - Vector2(BASE.x, BASE.y * 2.0), BASE * 2.0)
	var neck_top := base.position.y - HANDLE
	var neck := Rect2(Vector2(at.x - 3.5, neck_top), Vector2(7.0, HANDLE))
	item.draw_rect(neck.grow(1.6), Color(UiPalette.INK_950, alpha))
	item.draw_rect(neck, Color(UiPalette.OAK, alpha))
	ShapePaint.circle(ci, Vector2(at.x, neck_top), KNOB + 1.6, Color(UiPalette.INK_950, alpha))
	ShapePaint.circle(ci, Vector2(at.x, neck_top), KNOB, Color(UiPalette.OAK, alpha))
	item.draw_rect(base.grow(1.6), Color(UiPalette.INK_950, alpha))
	item.draw_rect(base, Color(UiPalette.MIRROR_RIM, alpha))
	var face := Rect2(base.position + Vector2(0.0, base.size.y - 3.0), Vector2(base.size.x, 3.0))
	item.draw_rect(face, Color(SignaturePaint.SAND, alpha))
	item.draw_line(
		base.position + Vector2(3.0, 2.0),
		base.position + Vector2(base.size.x * 0.5, 2.0),
		Color(UiPalette.IVORY, alpha * 0.8),
		1.6
	)
