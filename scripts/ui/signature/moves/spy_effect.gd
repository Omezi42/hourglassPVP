extends SignatureMove
## スパイの設置(GameDesign.md 9章):駒の頭上に真鍮の覗き窓が現れて覗き戸が上がり、相手の側から裏向きの札が1枚
## 窓の脇へ引き寄せられると、窓から青白い光の筋が札をなめて札がわずかに傾き、静止の輪が広がる(明日の手紙を今日のうちに開ける)。

const APPEAR := 0.1
const OPEN := 0.16
const FETCH := 0.18
const READ := 0.14
## 覗き窓の位置(駒の中心から)と大きさ、札の止まる位置(窓から)と引き寄せる距離、読まれて傾く角度。
const WINDOW := Vector2(0.0, -78.0)
const WINDOW_SIZE := 1.2
const REST := Vector2(42.0, 0.0)
const DISTANCE := 70.0
const TILT := 0.35
const TOP := 100.0


func top_extent() -> float:
	return TOP * zoom


func impact_at() -> float:
	return APPEAR + OPEN + FETCH + READ


func draw(item: CanvasItem, t: float) -> void:
	if targets.is_empty():
		return
	var alpha := fade_alpha(t) * minf(phase(t, 0.0, APPEAR) * 1.5, 1.0)
	var window := from + WINDOW * zoom
	var rest := window + REST * zoom
	var start := rest + PeekPaint.toward_foe(from, targets[0]) * DISTANCE * zoom
	var fetch := ease(phase(t, APPEAR + OPEN, FETCH), 0.5)
	var read := phase(t, APPEAR + OPEN + FETCH, READ)
	if fetch > 0.0:
		var leave := ease(phase(t, impact_at(), FADE), 2.0)
		var at := start.lerp(rest, fetch).lerp(start, leave)
		PeekPaint.card(item, at, TILT * sin(read * PI * 0.5), alpha * fetch, false, zoom)
		if read > 0.0 and read < 1.0:
			PeekPaint.beam(item, window, at, 1.0, alpha * sin(read * PI))
	PeekPaint.window(item, window, ease(phase(t, APPEAR, OPEN), 0.5), alpha, WINDOW_SIZE * zoom)
	SignaturePaint.pulse_ring(item, window, phase(t, impact_at(), FADE), alpha)
