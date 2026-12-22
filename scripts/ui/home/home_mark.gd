class_name HomeMark
extends SandTap
## 空に置いた紋章だけの入口(お知らせ・ルールブック・メニュー・縦のアカウント)。枠は持たない。

const REST_ALPHA := 0.86
const HOVER_GROW := 0.10
const PRESS_SHRINK := 0.10
## 知らせの丸。紋章の大きさに対する、中心の位置と半径。
const NOTICE_AT := Vector2(0.62, -0.5)
const NOTICE_RADIUS := 0.32
const NO_NOTICE := -1

var emblem: UiPaint.Emblem
## 知らせの丸の中の数。0なら丸だけ、負なら出さない。
var notice := NO_NOTICE:
	set(value):
		if notice != value:
			notice = value
			queue_redraw()


static func make(what: UiPaint.Emblem, hint: String) -> HomeMark:
	var mark := HomeMark.new()
	mark.emblem = what
	mark.tooltip_text = hint
	return mark


## `at` は紋章の中心。`gap` は隣の紋章との間隔で、押せる範囲はその幅いっぱいにする。
func place(at: Vector2, icon: float, gap: float) -> void:
	size = Vector2.ONE * icon
	position = at - size * 0.5
	reach = Vector2.ONE * (gap - icon) * 0.5
	queue_redraw()


func _draw() -> void:
	var color := SandPalette.today().text
	color.a = lerpf(REST_ALPHA, 1.0, _hover)
	var grown := size.x * (1.0 + HOVER_GROW * _hover - PRESS_SHRINK * _press)
	var center := size * 0.5
	UiPaint.draw_emblem(get_canvas_item(), emblem, center, grown, color)
	if notice > NO_NOTICE:
		SandMarks.notice(self, center + NOTICE_AT * size.x, NOTICE_RADIUS * size.x, notice)
