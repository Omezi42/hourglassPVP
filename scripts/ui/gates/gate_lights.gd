class_name GateLights
extends RefCounted
## 越えた強さの粒(GameDesign.md 9章・27章)。関門の足元に横へ、ホームと選ぶ画面では縦に積んで並べる。

const LEVELS := 3
## 粒の間(半径に対する比)。
const STEP := 3.4
const STACK_STEP := 1.9 / 0.8
const DIM_ON_SAND := 0.55
const DIM_ON_SKY := 0.22


## 足元の横並び。`at` は並びの中央。
static func draw_row(item: CanvasItem, at: Vector2, radius: float, lit: int, count: int) -> void:
	var palette := SandPalette.today()
	for i in count:
		var color := palette.accent if i < lit else Color(palette.ink, DIM_ON_SAND)
		ShapePaint.circle(
			item.get_canvas_item(), light_at(at, i, radius, count), radius, color, true
		)


static func light_at(at: Vector2, i: int, radius: float, count: int) -> Vector2:
	return at + Vector2((i - (count - 1) * 0.5) * radius * STEP, 0.0)


## 関門の数だけ、縦に3つずつ積んだ一覧。`area` の幅に `columns` 本を等しく並べ、あふれたら次の段へ送る。
static func draw_all(
	item: CanvasItem, area: Rect2, columns: int, radius: float, uid: String
) -> void:
	var palette := SandPalette.today()
	var gates := SoloGateLibrary.all_gates()
	var rows := ceili(gates.size() / float(columns))
	var step := Vector2((area.size.x - radius * 2.0) / (columns - 1), 0.0)
	var tall := radius * 2.0 + radius * STACK_STEP * (LEVELS - 1)
	step.y = 0.0 if rows < 2 else (area.size.y - tall) / (rows - 1)
	for i in gates.size():
		var level := SoloProgress.level_of(uid, gates[i].id)
		var foot := area.position + Vector2(radius, tall - radius)
		foot += Vector2((i % columns) * step.x, floorf(i / float(columns)) * step.y)
		for k in LEVELS:
			var color := palette.accent if k < level else Color(palette.soft, DIM_ON_SKY)
			var at := foot - Vector2(0.0, k * radius * STACK_STEP)
			ShapePaint.circle(item.get_canvas_item(), at, radius, color, true)
