extends SignatureMove
## ジェイラーの設置(GameDesign.md 9章):駒の頭上に太い鉄の輪に通した真鍮の鍵束が現れ、じゃらりと2度揺れてから、
## 前に出た1本の鍵が大きな錠前の鍵穴に差さってがちゃりと回り、錠前が閉まる(静止。今夜は誰も向きを変えるな)。

const APPEAR := 0.12
const JINGLE := 0.3
const TURN := 0.2
## 鍵束の輪の位置(駒の中心から)と半径、鍵の本数・長さ、揺れの振れ幅、錠前の位置(輪から)と大きさ。
const RING := Vector2(-26.0, -80.0)
const RING_R := 8.0
const KEYS := 4
const KEY_LEN := 22.0
const SWING := 0.5
const LOCK := Vector2(46.0, 6.0)
const LOCK_SIZE := 1.8
const TOP := 110.0


func top_extent() -> float:
	return TOP * zoom


func impact_at() -> float:
	return APPEAR + JINGLE + TURN


func draw(item: CanvasItem, t: float) -> void:
	var ci := item.get_canvas_item()
	var alpha := fade_alpha(t) * minf(phase(t, 0.0, APPEAR) * 1.6, 1.0)
	if alpha <= 0.0:
		return
	var ring := from + RING * zoom
	var jingle := phase(t, APPEAR, JINGLE)
	var sway := sin(jingle * TAU * 2.0) * SWING * (1.0 - jingle)
	var lock := ring + LOCK
	var turn := ease(phase(t, APPEAR + JINGLE, TURN), 0.5)
	SealPaint.padlock(item, lock, turn, alpha, LOCK_SIZE)
	for i in range(KEYS):
		var a := PI * 0.5 + sway + (float(i) - 1.5) * 0.35
		var tip := ring + Vector2.from_angle(a) * KEY_LEN
		if i == KEYS - 1:
			a = lerpf(a, 0.0, turn)
			tip = (
				ring.lerp(lock + Vector2(-9.0, 4.0), turn)
				+ Vector2.from_angle(a) * KEY_LEN * (1.0 - turn)
			)
		_key(
			item, ring + Vector2.from_angle(a) * RING_R, tip, alpha, turn if i == KEYS - 1 else 0.0
		)
	ShapePaint.arc(ci, ring, RING_R, 0.0, TAU, 16, Color(UiPalette.INK_950, alpha), 4.4, true)
	ShapePaint.arc(ci, ring, RING_R, 0.0, TAU, 16, Color(UiPalette.SEAL_IRON, alpha), 2.6, true)
	SignaturePaint.pulse_ring(item, lock, phase(t, impact_at(), FADE), alpha)


## 鍵1本。`bow` が輪、`tip` が歯の先。`twist`(0→1)で歯が縦から横へ回る。
func _key(item: CanvasItem, bow: Vector2, tip: Vector2, alpha: float, twist: float) -> void:
	var ci := item.get_canvas_item()
	var shaft := PackedVector2Array([bow, tip])
	ShapePaint.polyline(ci, shaft, Color(UiPalette.INK_950, alpha), 4.8, true)
	ShapePaint.polyline(ci, shaft, Color(UiPalette.SEAL_BRASS, alpha), 3.0, true)
	var dir := (tip - bow).normalized()
	var bit := dir.orthogonal() * lerpf(6.0, 2.0, twist)
	var teeth := PackedVector2Array([tip, tip + bit, tip + bit - dir * 5.0, tip - dir * 5.0])
	ShapePaint.convex_polygon(ci, teeth, Color(UiPalette.SEAL_BRASS, alpha))
	ShapePaint.circle(ci, bow, 4.6, Color(UiPalette.INK_950, alpha))
	ShapePaint.circle(ci, bow, 3.2, Color(UiPalette.SEAL_BRASS, alpha))
