class_name HandCardPaint
extends RefCounted
## 札の描画(GameDesign.md 9章「カードの面」)。`CardView.Mode.HAND` の `_draw()` から `draw(view)` を呼ぶ。
## `CardViewPaint` と同じく第1引数に `CardView` を取る static だけの層で、状態は `CardView` が持つ。
##
## 面(空・日・砂丘・器)は `CardFaceArt` が焼いた1枚の絵で、ここはその上へ変わりうるものを描く。
## 砂地の上に 名前 / キーワード、四隅に 左上=コスト / 右上=紋章 / 左下=攻撃力 / 右下=体力。
## 寸法はすべて `HAND_SIZE_PX` を基準にした比(`CardView._hand_scale()`)で決める。

const CORNER := 5.5
## 盤面に応じて下がったコスト・上がったコスト(トール)の色。
const COST_DOWN := UiPalette.GOOD
const COST_UP := UiPalette.FOE
const SELECT_WIDTH := 3.0
const SELECT_GROW := 2.0
## 名前とキーワードの行。砂地の始まりからの距離で、文字の大きさ「大」では字と一緒に広げる。
const NAME_FONT := 16
const NAME_GAP := 6.0
const NAME_PITCH := 15.0
const NAME_SIDE := 4.0
const NOTE_FONT := 12
const NOTE_GAP := 9.0
const NOTE_PITCH := 27.0
## キーワードの行の両脇を空ける幅(攻撃力と体力のぶん)。
const NOTE_SIDE := 29.0
const COST_AT := 13.0
const COST_RADIUS := 12.0
const STAT_INSET := 14.0
const STAT_RADIUS := 12.5
const SEAL_RADIUS := 10.0
const RARITY_HALF := 4.4
## 形がまだ無いカードを仮に示す紋章の大きさ。
const STAND_IN_RADIUS := 30.0
const HOVER_FILM := Color(1, 1, 1, 0.06)


static func draw(view: CardView) -> void:
	var ci := view.get_canvas_item()
	var s: float = view._hand_scale()
	var rect := Rect2(Vector2.ZERO, view.size)
	var tint: Color = view._tint()
	var ground := view.size.y * CardFaceArt.GROUND_RATIO
	var face := CardFaceArt.picture(view.card, view.size, view.shown_pixels(view.size.x))
	view.draw_texture_rect(face, CardFaceArt.picture_rect(rect), false, tint)
	if HourglassForms.form(view.card.art_key()) == null:
		SandMarks.seal(
			view, Vector2(view.size.x, ground) * 0.5, STAND_IN_RADIUS * s, view.card, tint
		)
	_ring(view, ci, rect, s)
	_labels(view, s, ground, tint)
	_numbers(view, s, tint)
	if RarityPaint.marked(view.card):
		var at := Vector2(view.size.x * 0.5, ground)
		SandMarks.rarity(view, at, RARITY_HALF * s, view.card, tint)
	if not view.card.is_spell:
		var corner := Vector2(view.size.x - STAT_INSET * s, STAT_INSET * s)
		SandMarks.seal(view, corner, SEAL_RADIUS * s, view.card, tint)
	if not view.badge.is_empty():
		CardViewPaint.badge(view, rect)
	if view._hovering and view.enabled:
		UiKit.fill(ci, UiKit.rr(rect, CORNER * s), HOVER_FILM)


## 選択中は水色の太い輪郭を外へ足す(守護の印と取り違えないよう別系統の色)。
static func _ring(view: CardView, ci: RID, rect: Rect2, s: float) -> void:
	var outer := UiKit.rr(rect.grow(SELECT_GROW), CORNER * s + SELECT_GROW)
	if view.deck_top:
		UiKit.stroke(ci, outer, UiPalette.SAND, SELECT_WIDTH * s)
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


## 名前とキーワード。砂地の上なので暗い字にする。
static func _labels(view: CardView, s: float, ground: float, tint: Color) -> void:
	var card: CardData = view.card
	var palette := SandPalette.of(HourglassForms.sand_color(card.art_key()))
	var f := TextSize.factor()
	CardViewText.centered(
		view,
		card.display_name,
		roundi(NAME_FONT * f * s),
		ground + (NAME_GAP + NAME_PITCH * f) * s,
		palette.ink * tint,
		view.size.x - NAME_SIDE * 2.0 * s
	)
	var note: String = CardViewPaint.keyword_text(view)
	if note.is_empty():
		return
	var side := NAME_SIDE if card.is_spell else NOTE_SIDE
	CardViewText.centered(
		view,
		note,
		roundi(NOTE_FONT * f * s),
		ground + (NOTE_GAP + NOTE_PITCH * f) * s,
		palette.ink_soft * tint,
		view.size.x - side * 2.0 * s
	)


## 数値は場に出た時点のもの。砂術は攻撃力と体力を持たないため、下の2つを出さない。
static func _numbers(view: CardView, s: float, tint: Color) -> void:
	var card: CardData = view.card
	var plate := SandPalette.of(HourglassForms.sand_color(card.art_key())).plate_low
	var cost := card.cost if view.play_cost < 0 else view.play_cost
	var cost_color := SandPalette.cost
	if cost != card.cost:
		cost_color = COST_DOWN if cost < card.cost else COST_UP
	var at := Vector2(COST_AT, COST_AT) * s
	SandMarks.number(view, view._font, at, COST_RADIUS * s, cost, cost_color, plate, true, tint)
	if card.is_spell:
		return
	var inset := STAT_INSET * s
	var radius := STAT_RADIUS * s
	var attack_at := Vector2(inset, view.size.y - inset)
	var health_at := view.size - Vector2(inset, inset)
	var attack := SandPalette.attack
	var health := SandPalette.health
	SandMarks.number(
		view, view._font, attack_at, radius, card.initial_attack, attack, plate, false, tint
	)
	SandMarks.number(
		view, view._font, health_at, radius, card.initial_health(), health, plate, false, tint
	)
