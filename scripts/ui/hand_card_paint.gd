class_name HandCardPaint
extends RefCounted
## 動かない札の描画(GameDesign.md 9章「カードの面」)。一覧・図鑑・デッキ・マリガンの `CardView.Mode.HAND` が
## `_draw()` から `draw(view)` を呼ぶ。面(空・日・砂丘・器)は `CardFaceArt` が焼いた1枚の絵で、
## その上の字と印は、対局の手札(`HandCard`)と同じ `CardFaceInk` が描く。

const CORNER := 5.5
const SELECT_WIDTH := 3.0
const SELECT_GROW := 2.0
const HOVER_FILM := Color(1, 1, 1, 0.06)


static func draw(view: CardView) -> void:
	var ci := view.get_canvas_item()
	var s: float = view._hand_scale()
	var rect := Rect2(Vector2.ZERO, view.size)
	var look := CardFaceInk.Look.new(view.card)
	look.tint = view.tint()
	if view.play_cost >= 0:
		look.cost = view.play_cost
	var face := CardFaceArt.picture(view.card, view.size, view.shown_pixels(view.size.x))
	view.draw_texture_rect(face, CardFaceArt.picture_rect(rect), false, look.tint)
	_ring(view, ci, rect, s)
	for part: CardFaceInk.Part in look.parts():
		if part != CardFaceInk.Part.FULL:
			var at := CardFaceInk.spot(part, look, 0.0).at * s
			CardFaceInk.paint(view, part, look, at, s)
	if not view.badge.is_empty():
		CardViewPaint.badge(view, rect)
	if view._hovering and view.enabled:
		UiKit.fill(ci, UiKit.rr(rect, CORNER * s), HOVER_FILM)


## 選択中は水色の太い輪郭を外へ足す(守護の印と取り違えないよう別系統の色)。
static func _ring(view: CardView, ci: RID, rect: Rect2, s: float) -> void:
	var outer := UiKit.rr(rect.grow(SELECT_GROW), CORNER * s + SELECT_GROW)
	if view.selected:
		UiKit.stroke(ci, outer, CardView.SELECT_CYAN, SELECT_WIDTH * s)
	elif view.unselect_amount > 0.01:
		var inset: float = CardView.UNSELECT_INSET * (1.0 - view.unselect_amount)
		UiKit.stroke(
			ci,
			UiKit.rr(rect.grow(-inset), CORNER * s),
			Color(CardView.SELECT_CYAN, view.unselect_amount),
			SELECT_WIDTH * s
		)
