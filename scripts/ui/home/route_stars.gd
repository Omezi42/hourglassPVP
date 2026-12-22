class_name RouteStars
extends RefCounted
## 遠征の道を、空の星座として左から右へ描く(GameDesign.md 9章・27章)。
## 遠征中はその道を、無いときは道の形だけを沈めた色で出す。

## 遠征が無いときの道の形(段ごとの行き先の数)と、つなぐ隣どうしの近さ。
const SAMPLE_COUNTS: Array[int] = [1, 2, 3, 2, 3, 1]
const SAMPLE_REACH := 0.4
## 星の並びが格子に見えないためのずれ。
const SCATTER: Array[Vector2] = [
	Vector2(0, 4),
	Vector2(4, -3),
	Vector2(-5, 2),
	Vector2(2, 6),
	Vector2(6, -4),
	Vector2(-3, 0),
	Vector2(3, 5),
	Vector2(0, -6),
]
const WALKED_WIDTH := 2.5
const AHEAD_WIDTH := 1.0
const AHEAD_ALPHA := 0.20
const STAR := 3.2
const STAR_WALKED := 5.0
const STAR_NOW := 7.0
const STAR_LAST := 6.5
const GLOW := 26.0
const GLOW_ALPHA := 0.7
const DIM := 0.45
const DIM_LAST := 0.25


static func draw(
	item: CanvasItem, area: Rect2, run: SoloRun, zoom: float, palette: SandPalette
) -> void:
	var ci := item.get_canvas_item()
	var counts := _counts(run)
	for link in _links(run, counts):
		var from := _at(area, counts, link.x, link.y)
		var to := _at(area, counts, link.x + 1, link.z)
		var on := _walked(run, link.x, link.y) and _walked(run, link.x + 1, link.z)
		ShapePaint.polyline(
			ci,
			PackedVector2Array([from, to]),
			palette.accent if on else Color(palette.text, AHEAD_ALPHA),
			WALKED_WIDTH if on else AHEAD_WIDTH,
			true
		)
	for column in counts.size():
		for row in counts[column]:
			_star(ci, _at(area, counts, column, row), run, Vector2i(column, row), zoom, palette)


static func _star(
	ci: RID, at: Vector2, run: SoloRun, place: Vector2i, zoom: float, palette: SandPalette
) -> void:
	var last := place.x == (SAMPLE_COUNTS.size() if run == null else run.route.size()) - 1
	var walked := _walked(run, place.x, place.y)
	var radius := STAR_LAST if last else STAR
	var color := palette.text.lerp(palette.sky_low, DIM_LAST if last else DIM)
	if walked:
		var now := place.x == run.chosen.size() - 1
		radius = STAR_NOW if now else STAR_WALKED
		color = palette.accent
		if now:
			UiKit.glow(ci, at, Vector2.ONE * GLOW * zoom, Color(palette.accent, GLOW_ALPHA))
	UiKit.fill(ci, UiKit.ellipse(at, Vector2.ONE * radius * zoom), color)


static func _counts(run: SoloRun) -> Array[int]:
	if run == null or run.route.is_empty():
		return SAMPLE_COUNTS
	var counts: Array[int] = []
	for column: Array in run.route:
		counts.append(column.size())
	return counts


## 道の1本ずつ(段 / 出る行き先 / 着く行き先)。
static func _links(run: SoloRun, counts: Array[int]) -> Array[Vector3i]:
	var links: Array[Vector3i] = []
	for column in counts.size() - 1:
		for row in counts[column]:
			if run != null and not run.route.is_empty():
				for next: int in run.route[column][row].get("next", []):
					links.append(Vector3i(column, row, next))
				continue
			for next in counts[column + 1]:
				var apart := absf(_share(row, counts[column]) - _share(next, counts[column + 1]))
				if apart <= SAMPLE_REACH:
					links.append(Vector3i(column, row, next))
	return links


static func _at(area: Rect2, counts: Array[int], column: int, row: int) -> Vector2:
	var share := Vector2(float(column) / (counts.size() - 1), _share(row, counts[column]))
	return area.position + area.size * share + SCATTER[(column * 3 + row) % SCATTER.size()]


static func _share(row: int, count: int) -> float:
	return (row + 0.5) / count


static func _walked(run: SoloRun, column: int, row: int) -> bool:
	return run != null and column < run.chosen.size() and run.chosen[column] == row
