class_name MatchInfoBand
extends Control
## 対局の片方のプレイヤーの情報(GameDesign.md 9章「対局画面の見た目」)。
## 名札・HP・マナ・山札と墓地と手札の枚数を、枠で囲わず空と砂へ直に置く。
##
## 帯は画面の幅いっぱいを受け持つが、押せるのは墓地などの字と、的になっている相手の帯だけ
## (ほかの所は手札や砂を押せるように通す)。

signal face_pressed
signal graveyard_pressed

enum Pile { DECK, GRAVEYARD, HAND }

const PILE_NAMES: Array[String] = ["山札", "墓地", "手札"]
const PILE_GAP := 1.0
const PILE_NUMBER_GAP := 0.28
## 押しやすいように、字のまわりへ広げる量。
const PILE_REACH := Vector2(6.0, 10.0)
const OPEN_LINE := 2.0
const PULSE_SECONDS := 0.45
const PULSE_GROW := 0.22
const NAME_GAP := 10.0
const MIN_NAME_FONT := 12
const ICON_RIM := 2.0
const RESET_NAMES: Array[String] = ["あなた", "相手"]

## 相手側かどうか。相手側だけ手札の枚数を出す。
var is_opponent := false:
	set(value):
		is_opponent = value
		_hp.is_opponent = value
		queue_redraw()
var display_name := "":
	set(value):
		display_name = value
		queue_redraw()
var icon_id := UserProfileLibrary.DEFAULT_ICON_ID:
	set(value):
		icon_id = value
		queue_redraw()
var title_id := UserProfileLibrary.DEFAULT_TITLE_ID:
	set(value):
		title_id = value
		queue_redraw()
## 攻撃の対象として選べる状態か。体力の溝の縁を光らせて示す。
var targetable := false:
	set(value):
		if targetable != value:
			targetable = value
			_hp.groove.targeted = value
## 自分の駒をこの帯へドラッグして放したときに呼ぶ処理。空なら受けない。
var drop_handler := Callable()
## 狙う指(ホバー・ドラッグ)が帯の上にいる。
var aimed := false:
	set(value):
		aimed = value
		_hp.groove.aimed = value
## いまこの側の手番か。
var active := false
## 砂がこぼれる・流れる先。
var grains: SandGrains:
	set(value):
		grains = value
		_hp.groove.grains = value
		_mana.grains = value

var _plan: MatchBandPlan
var _text := Color.WHITE
var _soft := Color.WHITE
var _hp := MatchHpMark.new()
var _mana := MatchManaMark.new()
var _counts: Array[int] = [0, 0, 0]
var _deck_top_open := false
var _hand_open := false
var _tracker := PressTracker.new()
var _pulse: PaintedShape
var _pulse_color := Color.WHITE
var _pulse_tween: Tween


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_hp)
	add_child(_mana)
	_pulse = PaintedShape.new(_paint_pulse)
	_pulse.visible = false
	add_child(_pulse)


## 座標の組と、下の面(空・砂)に合わせた字の色で置く。
func place(plan: MatchBandPlan, text: Color, soft: Color) -> void:
	_plan = plan
	_text = text
	_soft = soft
	position = plan.area.position
	size = plan.area.size
	_hp.color = text
	_mana.color = text
	_hp.place(plan, position)
	_mana.place(plan, position)
	queue_redraw()


## 対局の状態から自分の側の値をまとめて取り込む。`max_hp` は遠征だけ初期HPと異なる。
func show_state(state: MatchState, side: int, max_hp: int = MatchState.INITIAL_HP) -> void:
	_hp.show_hp(state.hp[side], max_hp)
	show_mana(state, side)
	# 相手の帯は、相手のシビルか自分のスカウトが場にいるとき、山札の一番上が見える。
	var viewer := MatchState.other_side(side)
	var top_open: bool = (
		MatchDeckTop.top_playable(state, side)
		or (is_opponent and CardPeekEffects.deck_top_seen(state, viewer))
	)
	var hand_seen: bool = is_opponent and CardPeekEffects.hand_seen(state, viewer)
	var counts: Array[int] = [
		state.deck[side].size(), state.graveyard[side].size(), state.hand[side].size()
	]
	if counts == _counts and top_open == _deck_top_open and hand_seen == _hand_open:
		return
	_counts = counts
	_deck_top_open = top_open
	_hand_open = hand_seen
	queue_redraw()


## マナだけを取り込む。支払ったぶんは、効果の演出を待たずに減らす。
func show_mana(state: MatchState, side: int) -> void:
	_mana.show_mana(
		state.mana[side], state.max_mana[side], CardEarlyBellEffects.next_mana_shift(state, side)
	)


## 前の対局の値を消す(次の対局の値が届くまで、前のHPや枚数が居座って見えないように)。
func reset() -> void:
	_hp.reset()
	_mana.reset()
	_counts = [0, 0, 0]
	_deck_top_open = false
	_hand_open = false
	active = false
	targetable = false
	_pulse.visible = false
	queue_redraw()


## 出す名前。まだ届いていなければ「あなた」「相手」。
func shown_name() -> String:
	if display_name.is_empty():
		return RESET_NAMES[1] if is_opponent else RESET_NAMES[0]
	return display_name


func show_emote(text: String) -> void:
	for child in get_children():
		if child is EmoteBubble:
			child.queue_free()
	var bubble := EmoteBubble.new()
	bubble.text = text
	bubble.is_opponent = is_opponent
	bubble.font_size = _plan.name_font
	bubble.measure()
	var rise := 0.0 if is_opponent else bubble.size.y
	bubble.position = _plan.emote_at - position - Vector2(0.0, rise)
	add_child(bubble)


func highlight_cost(count: int) -> void:
	_mana.highlight(count)


func flash_short(cost: int) -> void:
	_mana.flash_short(cost)


func spend_toward(count: int, target_global: Vector2) -> void:
	_mana.spend_toward(count, target_global)


func mana_label_global() -> Vector2:
	return _mana.number_global()


func deck_top_open() -> bool:
	return _deck_top_open


func hand_open() -> bool:
	return _hand_open


## 山札の字。ドロー・疲労の演出の出どころ。
func deck_pile_rect() -> Rect2:
	return pile_rect(Pile.DECK)


func hand_pile_rect() -> Rect2:
	return pile_rect(Pile.HAND)


func graveyard_rect() -> Rect2:
	return pile_rect(Pile.GRAVEYARD)


## HPの数字と溝(帯の中の位置)。本体を狙う的。
func hp_rect() -> Rect2:
	return _hp.rect()


## 体力の溝(帯の中の位置)。
func hp_bar_rect() -> Rect2:
	return Rect2(_hp.groove.position, _hp.groove.size)


func mana_rect() -> Rect2:
	return Rect2(_mana.position + _mana.rect().position, _mana.rect().size)


## 攻撃の矢印の先端が吸い付く先。溝の砂の端。
func hp_badge_global_center() -> Vector2:
	return _hp.groove.edge_global()


func play_shatter() -> void:
	_hp.groove.play_break()


## 山札の字を脈打たせる。`danger` は疲労。
func play_deck_pulse(danger: bool) -> void:
	_pulse_color = SandPalette.danger if danger else _text
	var rect := deck_pile_rect()
	_pulse.position = rect.get_center()
	_pulse.visible = true
	_pulse.repaint()
	if _pulse_tween != null and _pulse_tween.is_valid():
		_pulse_tween.kill()
	_pulse_tween = create_tween()
	_pulse_tween.tween_method(_set_pulse, 1.0, 0.0, PULSE_SECONDS)
	_pulse_tween.tween_callback(func() -> void: _pulse.visible = false)


## `pile` の字の矩形(帯の中の位置)。右端から、手札(相手だけ)・墓地・山札の順に並ぶ。
func pile_rect(pile: Pile) -> Rect2:
	if _plan == null:
		return Rect2()
	var right := _plan.piles_at - position
	var px := _plan.piles_font
	for i: int in [Pile.HAND, Pile.GRAVEYARD, Pile.DECK]:
		if i == Pile.HAND and not is_opponent:
			if pile == Pile.HAND:
				return Rect2(right.x - px, right.y - px, 0.0, px)
			continue
		var width := _pile_width(i)
		if i == pile:
			return Rect2(right.x - width, right.y - px, width, px * 1.25)
		right.x -= width + px * PILE_GAP
	return Rect2()


func _pile_width(pile: int) -> float:
	var font := TextGlyphs.ui_font()
	var px := _plan.piles_font
	var name_width := font.get_string_size(PILE_NAMES[pile], HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	var count := str(_counts[pile])
	var count_width := font.get_string_size(count, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	return name_width + px * PILE_NUMBER_GAP + count_width


func _has_point(point: Vector2) -> bool:
	if _plan == null:
		return false
	if targetable:
		return Rect2(Vector2.ZERO, size).has_point(point)
	return _pile_at(point) >= 0


func _pile_at(point: Vector2) -> int:
	for pile: int in Pile.values():
		if pile == Pile.HAND and not is_opponent:
			continue
		var rect := pile_rect(pile)
		if rect.grow_individual(PILE_REACH.x, PILE_REACH.y, PILE_REACH.x, PILE_REACH.y).has_point(
			point
		):
			return pile
	return -1


## 相手の帯へ駒を落として本体を殴る。押して選ぶ経路と同じ判定を `drop_handler` が持つ。
func _can_drop_data(_at_position: Vector2, data: Variant) -> bool:
	if not targetable or not drop_handler.is_valid() or not data is Dictionary:
		return false
	return (data as Dictionary).get("card_view") is CardView


func _drop_data(_at_position: Vector2, data: Variant) -> void:
	drop_handler.call((data as Dictionary)["card_view"])


func _gui_input(event: InputEvent) -> void:
	if _tracker.feed(event, size) != PressTracker.Result.CONFIRMED:
		return
	var at: Vector2 = (event as InputEventMouseButton).position
	if _pile_at(at) == Pile.GRAVEYARD:
		graveyard_pressed.emit()
	elif targetable:
		face_pressed.emit()


func _draw() -> void:
	if _plan == null:
		return
	_draw_icon()
	_draw_name()
	for pile: int in Pile.values():
		if pile != Pile.HAND or is_opponent:
			_draw_pile(pile)


func _draw_icon() -> void:
	var texture := UserProfileLibrary.get_icon_texture(icon_id)
	if texture == null:
		return
	var palette := SandPalette.today()
	var at := _plan.icon_at - position
	var radius := _plan.icon_radius
	var ci := get_canvas_item()
	UiKit.fill(ci, UiKit.ellipse(at, Vector2.ONE * (radius + ICON_RIM)), _soft)
	UiKit.fill(ci, UiKit.ellipse(at, Vector2.ONE * radius), palette.plate_low)
	var half := Vector2.ONE * (radius - 1.0)
	draw_texture_rect(texture, Rect2(at - half, half * 2.0), false)


func _draw_name() -> void:
	var font := TextGlyphs.ui_font()
	var title := UserProfileLibrary.get_title_display(title_id)
	var title_at := _plan.title_at - position
	draw_string(font, title_at, title, HORIZONTAL_ALIGNMENT_LEFT, -1, _plan.title_font, _soft)
	var at := _plan.name_at - position
	if _plan.name_beside and not title.is_empty():
		var width := font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, _plan.title_font).x
		at.x += width + NAME_GAP
	var shown := shown_name()
	var px := _plan.name_font
	var room := _plan.name_right - position.x - at.x
	while (
		px > MIN_NAME_FONT
		and font.get_string_size(shown, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > room
	):
		px -= 1
	draw_string(font, at, shown, HORIZONTAL_ALIGNMENT_LEFT, -1, px, _text)


func _draw_pile(pile: int) -> void:
	var rect := pile_rect(pile)
	var open := (pile == Pile.DECK and _deck_top_open) or (pile == Pile.HAND and _hand_open)
	_write_pile(self, pile, rect.position + Vector2(0.0, _plan.piles_font), _soft, _text)
	if open:
		# めくって見られる山は、字の下に砂色の線を引く。
		var line := Rect2(rect.position.x, rect.end.y, rect.size.x, OPEN_LINE)
		var accent := SandPalette.today().accent if is_opponent else SandPalette.today().ink
		draw_rect(line, accent)


func _write_pile(
	canvas: CanvasItem, pile: int, at: Vector2, name_color: Color, count_color: Color
) -> void:
	var font := TextGlyphs.ui_font()
	var px := _plan.piles_font
	var label := PILE_NAMES[pile]
	canvas.draw_string(font, at, label, HORIZONTAL_ALIGNMENT_LEFT, -1, px, name_color)
	var width := font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	canvas.draw_string(
		font,
		at + Vector2(width + px * PILE_NUMBER_GAP, 0.0),
		str(_counts[pile]),
		HORIZONTAL_ALIGNMENT_LEFT,
		-1,
		px,
		count_color
	)


func _set_pulse(value: float) -> void:
	_pulse.modulate.a = value
	_pulse.scale = Vector2.ONE * (1.0 + PULSE_GROW * value)


func _paint_pulse(shape: PaintedShape) -> void:
	if _plan == null:
		return
	var rect := deck_pile_rect()
	var at := rect.position - rect.get_center() + Vector2(0.0, _plan.piles_font)
	_write_pile(shape, Pile.DECK, at, _pulse_color, _pulse_color)
