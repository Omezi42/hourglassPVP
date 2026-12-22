class_name HomeMissions
extends SandTap
## 空に書いた「ミッション」(GameDesign.md 9章・23章)。今日の3つを1行ずつ、罫線そのものを進み具合の砂の山にする。
## 全体が1つのボタン。日課は目に入らないと忘れられるため、件数だけでなく中身まで見せる。

const TITLE := "ミッション"
const CLAIMABLE := "受け取れます"
const CLAIMED := "受け取り済み"
const BASELINE := 0.36
const TITLE_SHIFT := 0.16
const TITLE_TRACKING := 1.0
const CHEVRON_GAP := 14.0
const CHEVRON := 0.24
const CHEVRON_SLIDE := 5.0
const PRESS_SINK := 2.0
const COUNT_GAP := 14.0
const HEAP_DROP := 21.0
const HEAP_HEIGHT := 9.0
const NOTICE_RADIUS := 0.30
const NOTICE_LIFT := Vector2(0.12, -0.46)
const FAINT := 0.55

var _rows: Array[Dictionary] = []
var _layout: HomeLayout


func arrange(layout: HomeLayout) -> void:
	_layout = layout
	var rise := layout.head_font * 0.8
	position = layout.mission.position - Vector2(0.0, rise)
	size = layout.mission.size + Vector2(0.0, rise)
	queue_redraw()


func show_rows(rows: Array[Dictionary]) -> void:
	_rows = rows
	queue_redraw()


func _draw() -> void:
	if _layout == null:
		return
	var palette := SandPalette.today()
	var head := _layout.head_font
	var top := head * 0.8 + _press * PRESS_SINK
	var at := Vector2(-head * TITLE_SHIFT, top + head * BASELINE)
	var end := at.x + SandText.title(self, TITLE, at, head, palette.text, TITLE_TRACKING)
	var done := 0
	var waiting := 0
	for row in _rows:
		done += 1 if row["done"] else 0
		waiting += 1 if row["done"] and not row["claimed"] else 0
	if waiting > 0:
		# 見出しの右肩。横へ並べると、縦の狭い列で「今日 N/3 達成」が縮む。
		var radius := head * NOTICE_RADIUS
		SandMarks.notice(self, Vector2(end, top) + NOTICE_LIFT * head, radius, waiting)
	end += CHEVRON_GAP
	var tip := Vector2(end + _hover * CHEVRON_SLIDE, top)
	SandText.chevron(self, tip, head * CHEVRON, palette.soft.lerp(palette.text, _hover))
	SandText.line(
		self,
		"今日 %d/%d 達成" % [done, _rows.size()],
		Vector2(size.x, top + head * 0.32),
		_layout.note_font,
		palette.soft,
		HORIZONTAL_ALIGNMENT_RIGHT,
		size.x - end - CHEVRON_GAP
	)
	for i in _rows.size():
		_draw_row(_rows[i], top + _layout.row_top + _layout.row_step * i, palette)


## `y` は字の足元の線。
func _draw_row(row: Dictionary, y: float, palette: SandPalette) -> void:
	var goal := maxi(int(row["goal"]), 1)
	var progress := int(row["progress"])
	var claimed: bool = row["claimed"]
	var used := _draw_state(row, y, palette)
	SandText.line(
		self,
		str(row["text"]),
		Vector2(0.0, y),
		_layout.body_font,
		Color(palette.text, FAINT) if claimed else palette.text,
		HORIZONTAL_ALIGNMENT_LEFT,
		size.x - used - COUNT_GAP
	)
	var rate := float(progress) / goal
	SandMarks.heap(self, Vector2(0.0, y + HEAP_DROP), size.x, rate, HEAP_HEIGHT, palette)


## 右端の「6/10」か、受け取りの状態。戻り値は使った幅。
func _draw_state(row: Dictionary, y: float, palette: SandPalette) -> float:
	var body := _layout.body_font
	var right := Vector2(size.x, y)
	var side := HORIZONTAL_ALIGNMENT_RIGHT
	if row["claimed"]:
		return SandText.line(self, CLAIMED, right, body - 4, Color(palette.soft, FAINT), side)
	if row["done"]:
		return SandText.line(self, CLAIMABLE, right, body - 2, palette.accent, side)
	var used := SandText.line(self, "/%d" % int(row["goal"]), right, body - 4, palette.soft, side)
	right.x -= used + 2.0
	return (
		used + SandText.line(self, str(int(row["progress"])), right, body + 4, palette.text, side)
	)
