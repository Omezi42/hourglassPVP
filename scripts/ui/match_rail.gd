class_name MatchRail
extends Control
## 手番の板(GameDesign.md 9章「対局画面の見た目」)。2つの砂丘の境に渡した、画面の幅いっぱいの黒い板。
## 左から 反転権の粒・コイン・持ち時間・ターン終了。
##
## `SandScene` の相手の砂丘と自分の砂丘のあいだへ挟む。板の下端を自分の砂丘が埋める。

const LIP := 9.0
const OUTSIDE := 14.0

var flip := MatchFlipMark.new()
var coin := MatchCoinMark.new()
var clock := MatchClockMark.new()
var turn_end := MatchTurnEnd.new()


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	for part: Control in [turn_end, clock.band, flip, coin, clock]:
		add_child(part)


func place(layout: CardMatchLayout) -> void:
	position = layout.rail_rect.position
	size = layout.rail_rect.size
	var portrait := layout.portrait
	turn_end.position = layout.turn_end_rect.position - position
	turn_end.size = layout.turn_end_rect.size
	turn_end.label_font = 40 if portrait else 32
	flip.position = layout.flip_mark_rect.position - position
	flip.size = layout.flip_mark_rect.size
	flip.stacked = portrait
	flip.inset = 26.0 if portrait else 32.0
	flip.label_font = 26 if portrait else 19
	flip.side_font = 20 if portrait else 14
	flip.dot_radius = 7.0 if portrait else 6.0
	coin.position = layout.coin_rect.position - position
	coin.size = layout.coin_rect.size
	coin.stacked = portrait
	coin.coin_radius = 15.0 if portrait else 12.0
	coin.label_font = 22 if portrait else 17
	clock.position = layout.clock_rect.position - position
	clock.size = layout.clock_rect.size
	clock.label_font = 34 if portrait else 26
	clock.band.position = Vector2(0.0, -MatchClockMark.BAND_RAISE)
	clock.band.size = Vector2(size.x, MatchClockMark.BAND_HEIGHT)
	for part: Control in [turn_end, flip, coin, clock]:
		part.queue_redraw()
	queue_redraw()


## 画面の色が替わったとき。
func repaint() -> void:
	queue_redraw()
	for part: Control in [turn_end, flip, coin, clock]:
		part.queue_redraw()


func _draw() -> void:
	var face := Rect2(Vector2(-OUTSIDE, 0.0), size + Vector2(OUTSIDE * 2.0, 0.0))
	SandSlab.draw_plank(get_canvas_item(), face, SandPalette.today(), LIP)
