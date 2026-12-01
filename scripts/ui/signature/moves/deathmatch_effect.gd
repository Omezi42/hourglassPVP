extends SignatureMove
## デスマッチの砂術(GameDesign.md 9章):相手の駒の足元から鉄の杭が順に突き出して輪の柵になり、手前に紅い閂ががたんと渡ると、
## 柵の中で2本の細剣が左右から振り下ろされて交わり、紅い光と火花が散る(打撃。柵の扉は外からしか開かない)。

const RISE := 0.3
const SHUT := 0.1
const CROSS := 0.14
## 柵の輪の半径と中心(駒の中心から)、杭の本数・高さ・太さ・穂先、閂の高さ(杭の根元から)と半分の長さ、剣の交わる位置。
const RING := Vector2(48.0, 15.0)
const RING_AT := Vector2(0.0, 30.0)
const STAKES := 14
const STAKE_H := 46.0
const STAKE_W := 5.0
const SPIKE := 4.0
const BAR_Y := 18.0
const BAR := 40.0
const CLASH := Vector2(0.0, -10.0)


func impact_at() -> float:
	return RISE + SHUT + CROSS


func draw(item: CanvasItem, t: float) -> void:
	if targets.is_empty():
		return
	var alpha := fade_alpha(t)
	var center := targets[0] + RING_AT
	_stakes(item, center, t, alpha, false)
	DuelPaint.clash(item, targets[0] + CLASH, phase(t, RISE + SHUT, CROSS), alpha)
	_stakes(item, center, t, alpha, true)
	var shut := back_out(phase(t, RISE, SHUT))
	if shut > 0.0:
		var ci := item.get_canvas_item()
		var y := center.y + RING.y - BAR_Y
		var bar := PackedVector2Array(
			[Vector2(center.x - BAR * shut, y), Vector2(center.x + BAR * shut, y)]
		)
		ShapePaint.polyline(ci, bar, Color(UiPalette.INK_950, alpha), 6.4, true)
		ShapePaint.polyline(ci, bar, Color(UiPalette.DUEL_CRIMSON, alpha), 4.4, true)
	var hit := phase(t, impact_at(), FADE)
	DuelPaint.flash(item, targets[0] + CLASH, hit, alpha, UiPalette.DUEL_CRIMSON)
	SignaturePaint.sparks(item, targets[0] + CLASH, hit, alpha)


## 輪の柵の杭。奥の半分(`front` が偽)は暗く細く、手前の半分は明るく描く。奥から順に根元から突き出す。
func _stakes(item: CanvasItem, center: Vector2, t: float, alpha: float, front: bool) -> void:
	var ci := item.get_canvas_item()
	for i in range(STAKES):
		var a := TAU * float(i) / float(STAKES) - PI * 0.5
		if (sin(a) > 0.0) != front:
			continue
		var order := (sin(a) + 1.0) * 0.5
		var rise := ease(phase(t, RISE * 0.6 * order, RISE * 0.4), 0.5)
		if rise <= 0.0:
			continue
		var base := center + Vector2(cos(a) * RING.x, sin(a) * RING.y)
		var top := base - Vector2(0.0, STAKE_H * rise)
		var shade := UiPalette.STEEL.darkened(0.25) if front else UiPalette.CAST_IRON
		var width := STAKE_W * (1.0 if front else 0.8)
		var post := PackedVector2Array([base, top])
		ShapePaint.polyline(ci, post, Color(UiPalette.INK_950, alpha), width + 2.0, true)
		ShapePaint.polyline(ci, post, Color(shade, alpha), width, true)
		var spike := PackedVector2Array(
			[top + Vector2(-width, 0.0), top + Vector2(width, 0.0), top - Vector2(0.0, SPIKE)]
		)
		ShapePaint.convex_polygon(ci, spike, Color(shade.lightened(0.2), alpha))
