extends SignatureMove
## ミラージュの設置(GameDesign.md 9章):駒から陽炎の金の波線が幾重にも横へ広がって盤を渡り、入れ替わる駒それぞれが
## 揺らぐ蜃気楼の像に包まれて逆さの影が淡く浮かび、水色の反転の輪が広がる(反転。揺らいだ向こうに自分の陣が見える)。

const SHIMMER := 0.26
const WAVER := 0.3
## 陽炎の波線の本数・間隔・揺れの幅と細かさ、広がりきった半分の幅、駒を包む像の半分の大きさと揺れの幅。
const LINES := 4
const LINE_GAP := 9.0
const AMPLITUDE := 3.0
const RIPPLE := 0.08
const SPREAD := 260.0
const GHOST := Vector2(22.0, 30.0)
const WOBBLE := 4.0
const POINTS := 33


func impact_at() -> float:
	return SHIMMER + WAVER


func sound() -> int:
	return SoundBank.Sfx.SIG_MIRAGE


func draw(item: CanvasItem, t: float) -> void:
	var ci := item.get_canvas_item()
	var alpha := fade_alpha(t)
	var spread := ease(phase(t, 0.0, SHIMMER), 0.5) * SPREAD
	for i in range(LINES):
		var y := from.y + (float(i) - float(LINES - 1) * 0.5) * LINE_GAP * zoom
		var line := PackedVector2Array()
		for k in range(POINTS):
			var x := from.x - spread + 2.0 * spread * float(k) / float(POINTS - 1)
			line.append(Vector2(x, y + sin(x * RIPPLE + t * 18.0 + float(i)) * AMPLITUDE * zoom))
		var fade := 1.0 - phase(t, SHIMMER, WAVER) * 0.6
		ShapePaint.polyline(ci, line, Color(UiPalette.HEAT_HAZE, alpha * 0.55 * fade), 2.0, true)
	var waver := phase(t, SHIMMER, WAVER)
	for target in targets:
		_ghost(item, target, waver, t, alpha)
		MirrorPaint.spin_ring(item, target, phase(t, impact_at(), FADE), alpha)


## 駒を包む揺らぐ像。上下に逆さの影が重なり、`waver`(0→1)で濃くなる。
func _ghost(item: CanvasItem, at: Vector2, waver: float, t: float, alpha: float) -> void:
	if waver <= 0.0 or alpha <= 0.0:
		return
	var ci := item.get_canvas_item()
	var half := GHOST * zoom
	for flip: float in [1.0, -1.0]:
		var outline := PackedVector2Array()
		for k in range(POINTS):
			var a := TAU * float(k) / float(POINTS - 1)
			var wobble := sin(a * 5.0 + t * 20.0) * WOBBLE * zoom * waver
			var r := Vector2(cos(a) * (half.x + wobble), sin(a) * half.y)
			outline.append(at + Vector2(r.x, r.y * flip - (half.y * 0.6 if flip < 0.0 else 0.0)))
		var color := UiPalette.MIRAGE_GHOST if flip > 0.0 else UiPalette.HEAT_HAZE
		ShapePaint.polyline(ci, outline, Color(color, alpha * waver * 0.7), 2.2, true)
