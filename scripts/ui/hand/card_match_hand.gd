class_name CardMatchHand
extends Control
## 自分の手札の並びと、札の動き(GameDesign.md 9章「操作」「札で読む」・Architecture.md 10.25節)。
##
## 札の行き先は毎コマ `CardMatchSelection` から決め、ばねで追わせる(手で動かすものは止める所が
## 決まっていないため、尺の決まった Tween では途中で行き先が変わるたびに動きが途切れる)。
## 止まっている札には触らない。手前に出す順は子の並びで決め、変わったときだけ並べ直す。

## 読む大きさ(1単位あたりの画素)。
const READ_UNIT := 2.12
const READ_UNIT_PORTRAIT := 2.75
const READ_MARGIN := 10.0
const READ_BOTTOM := 8.0
## タッチと縦では、指に隠れないよう手札の上へ出す。その下端を手札の上端へ重ねる量。
const READ_OVERLAP := 24.0
## 読んでいる札の隣が避ける量の、離れるごとの減り方。
const ROOM_FALLOFF := 0.42
const FAN_DEGREES := 3.0
const FAN_DROP := 4.0
const TURN_SINK := 6.0
## 沈みの濃さ。出せない札・相手の番の手札・読んでいる間に残す割合。
const DIM_UNUSABLE := 0.7
const DIM_AWAY := 0.55
const DIM_READING := 0.35
const DIM_TUGGED := 0.4
## 持っている札。
const HELD_GROW := 1.14
const HELD_OFFSET := Vector2(0.0, -10.0)
const GRAB_KEEP := 0.4
const GRAB_EASE := 9.0
const SWING := 0.00042
const SWING_MAX := 0.32
## 押して浮かせた札。
const FLOAT_LIFT := 58.0
const FLOAT_BOB := 4.0
const FLOAT_BOB_SPEED := 3.2
## 出せない札は、少しだけ重く付いてくる。
const TUG_REACH := 300.0
const TUG_FOLLOW := 0.16
const TUG_LIFT := 26.0
## 構えた砂術は、持ち上げた場所から指の側へ少しだけ寄る。
const AIM_FOLLOW := 0.22
const AIM_DROP := 6.0
## くぼみの上に立った器。指の側への寄り・浮き・枠を移るときの跳び。
const STAND_FOLLOW := Vector2(0.10, 0.05)
const STAND_REACH := 12.0
const STAND_FLOAT := 15.0
const STAND_BODY := 80.0
const HOP := 0.55
const HOP_MAX := 62.0
const HOP_FROM := 0.6
const FOOT_EASE := 20.0
const LIFT_EASE := 24.0
## ばねの硬さ。
const STIFF_REST := 260.0
const STIFF_READ := 420.0
const STIFF_HELD := 620.0
const STIFF_STAND := 320.0
const STIFF_FLOAT := 240.0
const STIFF_UNIT := 460.0
const DAMPING := 0.86
const UNIT_DAMPING := 0.80
const TILT_EASE := 16.0
## ばねを刻む細かさ。重い端末で1コマが長くても暴れないようにする。
const STEP := 1.0 / 120.0
const MAX_DELTA := 1.0 / 15.0
## 1秒あたりの進み。育つ・縮む / ほどける・札へ戻る / 縁の光 / 沈み / 理由の字。
const OPEN_SPEED := Vector2(7.5, 9.0)
const MELT_SPEED := Vector2(6.5, 7.5)
const RING_SPEED := 9.0
const DIM_SPEED := 5.0
const NOTE_SPEED := 8.0
## 札がほどけ始めたと見せる割合と、そのとき散る粒。使った砂術は全部が粒になる。
const MELT_BURST_AT := 0.25
const MELT_GRAINS := 46
const SPELL_GRAINS := 70
## 押して断られた札の首振りと、理由を出しておく秒数。
const REFUSE_KICK := 900.0
const REFUSE_SECONDS := 1.1
## 引いた札: 出始めの大きさと、複数枚の間隔。
const DRAW_UNIT := 0.4
const DRAW_TILT := 0.6
const DRAW_STAGGER := 0.09
## 押して枠を選んだ札が、枠の上まで札のまま運ばれる秒数と、ほどけ始める近さ。
const TRIP_SECONDS := 0.30
const TRIP_NEAR := 70.0
## 札に触れたと見なす余白と、読んでいる札から手札の外へ出たと見なす高さ。
const TOUCH_MARGIN := 8.0
const TOP_MARGIN := 4.0
const MENU_MARGIN := 6.0
## 止まったと見なす小ささ。
const REST_GAP := 0.05
const REST_SPEED := 2.0


## 札1枚の動き。
class Motion:
	extends RefCounted
	var at := Vector2.ZERO
	var speed := Vector2.ZERO
	var unit := 1.0
	var unit_speed := 0.0
	var tilt := 0.0
	## 引かれて出てくるまでの待ち。
	var wait := 0.0
	var refused := 0.0
	var usable := true
	var still := false


## 札の行き先。
class Goal:
	extends RefCounted
	var at := Vector2.ZERO
	var unit := 1.0
	var tilt := 0.0
	var open := 0.0
	var melt := 0.0
	var dim := 0.0
	var ring := 0.0
	var stiff := STIFF_REST
	var swings := false
	## 手前に出す順(大きいほど手前)。
	var front := 0


## 場へ出る札。枠の上で器になりきったら `done` へ浮いている高さを渡す。`done` が来るまでは器のまま待つ。
class Trip:
	extends RefCounted
	var card: HandCard
	var slot := -1
	var time := 0.0
	var done := Callable()


var cards: Array[HandCard] = []
## 指(カーソル)の位置。`CardMatchGesture` が書く。
var pointer := Vector2.ZERO
## 読んでいる札と、出せないのに持ち上げている札。
var reading: HandCard:
	set(value):
		if reading == value:
			return
		reading = value
		if value != null:
			_put_words(value)
var tugged: HandCard

var _screen: Control
var _motions := {}
var _trips: Array[Trip] = []
## 使った手の間だけ、手札から抜く札を控える(`send_off()` から `sent_off()` まで)。
var _leaving: HandCard
var _leaving_slot := -1
var _grab := Vector2.ZERO
var _was_held: HandCard
var _order: Array[HandCard] = []
var _draw_from := Vector2.ZERO
var _draw_left := 0
var _fade: Tween
var _clock := 0.0


func _init(screen: Control) -> void:
	_screen = screen
	mouse_filter = Control.MOUSE_FILTER_IGNORE


# --- 手札と札を合わせる ---------------------------------------------------


## 状態の手札に札を合わせる。無くなった札は消え、増えた札は引いたものなら山札から来る。
func sync(hand: Array) -> void:
	var kept: Array[HandCard] = []
	var next := 0
	var drawn := 0
	for data: CardData in hand:
		var found: HandCard = null
		for i in range(next, cards.size()):
			if cards[i].card_data() == data:
				found = cards[i]
				next = i + 1
				break
		if found == null:
			found = _add(data, drawn)
			drawn += 1
		kept.append(found)
	for card in cards:
		if not kept.has(card):
			_drop(card)
	cards = kept
	_draw_left = 0
	var state: MatchState = _screen.state
	var side: int = _screen.my_side
	var own: int = state.hand[side].size()
	for i in cards.size():
		var card := cards[i]
		card.set_cost(state.play_cost(side, card.card_data()))
		card.ring_color = SandPalette.select if i < own else SandPalette.today().sand_mid
		_motion(card).usable = state.can_play(side, i) or state.can_cast(side, i)
		_motion(card).still = false
	if reading != null:
		_put_words(reading)


func _add(data: CardData, drawn: int) -> HandCard:
	var card := HandCard.new(data)
	add_child(card)
	var motion := Motion.new()
	_motions[card] = motion
	card.open_unit = _read_unit()
	motion.unit = _rest_unit()
	if _draw_left > drawn:
		motion.at = _draw_from
		motion.unit *= DRAW_UNIT
		motion.tilt = DRAW_TILT
		motion.wait = drawn * DRAW_STAGGER
		card.visible = motion.wait <= 0.0
	else:
		motion.at = Vector2.INF
	return card


func _drop(card: HandCard) -> void:
	_motions.erase(card)
	if reading == card:
		reading = null
	if tugged == card:
		tugged = null
	if _was_held == card:
		_was_held = null
	card.queue_free()


func _put_words(card: HandCard) -> void:
	var state: MatchState = _screen.state
	card.set_words(CardWords.live_paragraphs(state, _screen.my_side, card.card_data()))


func _motion(card: HandCard) -> Motion:
	return _motions[card]


## このあと増える `count` 枚は、`origin`(山札)から飛んでくる。
func queue_draw_from(origin: Vector2, count: int) -> void:
	_draw_from = origin
	_draw_left += count


## 札を使う手を打つ直前。使う札を控え、場に出る札なら `hand_over()` で引き取れるようにする。
func send_off(index: int, slot := -1) -> void:
	_leaving = cards[index] if index >= 0 and index < cards.size() else null
	_leaving_slot = slot


## いま枠 `slot` へ出た札を、場へ運ぶ札として渡す。手元の札でなければ null。
func hand_over(slot: int) -> Trip:
	if _leaving == null or slot != _leaving_slot:
		return null
	var trip := Trip.new()
	trip.card = _leaving
	trip.slot = slot
	_trips.append(trip)
	return trip


## 手を打ち終えた。使えていれば手札から抜く(残りはその場で詰まる)。
func sent_off(used: bool) -> void:
	var card := _leaving
	_leaving = null
	_leaving_slot = -1
	if not used or card == null or not cards.has(card):
		return
	cards.erase(card)
	if card.card_data().is_spell:
		_burst(card, SPELL_GRAINS)
	if _trips.any(func(trip: Trip) -> bool: return trip.card == card):
		if reading == card:
			reading = null
		tugged = null
		return
	_drop(card)


## 枠の上で器になりきったら `done` を呼ぶ(`CardPlaceFx`)。
func deliver(done: Callable, trip: Trip) -> void:
	trip.done = done


## 運んでいる途中の札を、着いたことにする(`CardMatchFastForward`)。あれば true。
func finish_trips() -> bool:
	var ready := _trips.filter(func(trip: Trip) -> bool: return trip.done.is_valid())
	for trip: Trip in ready:
		_arrive(trip)
	return not ready.is_empty()


func _arrive(trip: Trip) -> void:
	_trips.erase(trip)
	var lift := trip.card.stand_lift if trip.card.melt >= 1.0 else 0.0
	_drop(trip.card)
	trip.done.call(lift)


## 前の対局の札を残さない。
func reset() -> void:
	for trip in _trips:
		_drop(trip.card)
	_trips.clear()
	for card in cards:
		_drop(card)
	cards.clear()
	_leaving = null
	_leaving_slot = -1
	_draw_left = 0


## 手札を隠す・戻す(マリガンの後ろに同じ札が二重に見えないように)。
func fade(shown: bool, duration: float) -> void:
	if _fade != null and _fade.is_valid():
		_fade.kill()
	var goal := 1.0 if shown else 0.0
	if duration <= 0.0:
		modulate.a = goal
		return
	_fade = create_tween()
	_fade.tween_property(self, "modulate:a", goal, duration)


## 向き・文字の大きさが変わった。字を組み直し、いまの場所へ置く。
func rearrange() -> void:
	for card in cards:
		card.open_unit = _read_unit()
		card.repaint()
		_motion(card).at = Vector2.INF


## 出せない札を押した。首を振り、わけを札の上に出す。
func refuse(card: HandCard, why: String) -> void:
	card.note = why
	var motion := _motion(card)
	motion.refused = REFUSE_SECONDS
	motion.speed.x += REFUSE_KICK
	motion.still = false


# --- 問い合わせ -----------------------------------------------------------


func index_of(card: HandCard) -> int:
	return cards.find(card)


## 選んでいる・持っている札。
func picked() -> HandCard:
	var selection: CardMatchSelection = _screen.selection
	if not selection.holds_card() or selection.hand_index >= cards.size():
		return null
	return cards[selection.hand_index]


## 札の中心(画面の位置)。
func center_of(index: int) -> Vector2:
	return cards[index].position if index >= 0 and index < cards.size() else size * 0.5


## 並びの中での札の矩形。誘導対局が囲む。
func rect_of(index: int) -> Rect2:
	var half := CardView.HAND_SIZE_PX * _rest_unit() * 0.5
	var at := _rest_at(index)
	if cards[index] == picked():
		at.y -= FLOAT_LIFT
	return Rect2(at - half, half * 2.0)


func usable_rects() -> Array[Rect2]:
	var found: Array[Rect2] = []
	for i in cards.size():
		if _motion(cards[i]).usable:
			found.append(rect_of(i))
	return found


## 指の下の札。カーソルなら、読んでいる札の大きくなった面の上も同じ札と見なす。
func index_at(at: Vector2) -> int:
	if cards.is_empty() or not Rect2(Vector2.ZERO, size).has_point(at):
		return -1
	var layout := CardMatchLayout.current()
	if at.y < layout.hand_top - TOP_MARGIN:
		if reading != null and not _above_hand() and reading.rect().has_point(at):
			return cards.find(reading)
		return -1
	if layout.menu_rect.grow(MENU_MARGIN).has_point(at):
		return -1
	var best := -1
	var near := CardView.HAND_SIZE_PX.x * _rest_unit() * 0.5 + TOUCH_MARGIN
	for i in cards.size():
		var gap := absf(_rest_at(i).x - at.x)
		if gap < near:
			near = gap
			best = i
	return best


## 読む札を手札の上へ出すか。
func _above_hand() -> bool:
	return TouchInput.active or CardMatchLayout.current().portrait


func _rest_unit() -> float:
	return CardMatchLayout.current().hand_scale


## 読む大きさ。文字の大きさの設定を掛け、画面の高さに収める。
func _read_unit() -> float:
	var layout := CardMatchLayout.current()
	var wanted := (READ_UNIT_PORTRAIT if layout.portrait else READ_UNIT) * TextSize.factor()
	var room := layout.screen_size.y - READ_BOTTOM * 2.0
	return minf(wanted, room / CardFaceInk.SPELL_OPEN_HEIGHT)


# --- 並び -----------------------------------------------------------------


func _rest_at(index: int) -> Vector2:
	var layout := CardMatchLayout.current()
	var shown := CardView.HAND_SIZE_PX * layout.hand_scale
	var count := cards.size()
	var usable := layout.hand_area.size.x
	# 扇の両端の札は傾いたぶん外へ張り出すため、その幅を除いた中へ並べる。
	if layout.hand_fan and count > 1:
		usable -= shown.y * sin(deg_to_rad(FAN_DEGREES * (count - 1) * 0.5)) * 2.0
	var step := shown.x + CardMatchLayout.HAND_GAP
	if count > 1:
		step = minf(step, (usable - shown.x) / (count - 1))
	var off := index - (count - 1) * 0.5
	var y := layout.hand_top + shown.y * 0.5
	if not _own_turn():
		y += TURN_SINK
	if layout.hand_fan:
		y += off * off * FAN_DROP
	return Vector2(layout.hand_area.get_center().x + off * step, y)


func _own_turn() -> bool:
	return _screen.state != null and _screen.state.current_turn == _screen.my_side


func _rest(index: int) -> Goal:
	var goal := Goal.new()
	goal.at = _rest_at(index)
	goal.unit = _rest_unit()
	if CardMatchLayout.current().hand_fan:
		goal.tilt = deg_to_rad((index - (cards.size() - 1) * 0.5) * FAN_DEGREES)
	if not _own_turn():
		goal.dim = DIM_AWAY
	elif not _motion(cards[index]).usable:
		goal.dim = DIM_UNUSABLE
	# 山札の一番上から並べた札は、いつも縁が砂色に光る。
	goal.ring = float(index >= _screen.state.hand[_screen.my_side].size())
	return goal


func _goal(index: int) -> Goal:
	var goal := _rest(index)
	var card := cards[index]
	if card == picked():
		return _pick(goal, card)
	if card == tugged:
		return _tug(goal)
	if card == reading:
		return _read(goal, card)
	if reading != null and not _above_hand():
		_make_room(goal, index)
	return goal


func _read(goal: Goal, card: HandCard) -> Goal:
	goal.open = 1.0
	goal.tilt = 0.0
	goal.unit = _read_unit()
	goal.dim *= DIM_READING
	goal.stiff = STIFF_READ
	goal.front = cards.size() + 1
	var half := Vector2(CardFaceInk.WIDTH, CardFaceInk.height(card.card_data(), 1.0))
	half *= goal.unit * 0.5
	goal.at.x = clampf(goal.at.x, half.x + READ_MARGIN, size.x - half.x - READ_MARGIN)
	goal.at.y = size.y - half.y - READ_BOTTOM
	if _above_hand():
		var top := CardMatchLayout.current().hand_top
		goal.at.y = maxf(top - half.y + READ_OVERLAP, half.y + READ_BOTTOM)
	return goal


## 読んでいる札の隣は、離れるほど小さく外へ避ける。
func _make_room(goal: Goal, index: int) -> void:
	var gap := index - cards.find(reading)
	var room := CardFaceInk.WIDTH * (_read_unit() - _rest_unit()) * 0.5
	var pitch := absf(_rest_at(1).x - _rest_at(0).x)
	goal.at.x += signf(gap) * maxf(room - (absf(gap) - 1.0) * pitch * ROOM_FALLOFF, 0.0)
	goal.front = cards.size() - absi(gap)


func _tug(goal: Goal) -> Goal:
	var pull := (pointer - goal.at).limit_length(TUG_REACH) * TUG_FOLLOW
	goal.at += pull - Vector2(0.0, TUG_LIFT)
	goal.unit *= HELD_GROW
	goal.tilt = 0.0
	goal.dim = DIM_TUGGED
	goal.stiff = STIFF_HELD
	goal.swings = true
	goal.front = cards.size() + 2
	return goal


## 使おうとしている札。浮いて待つ・指に付く・砂丘の上で器になる・構える。
func _pick(goal: Goal, card: HandCard) -> Goal:
	var selection: CardMatchSelection = _screen.selection
	var rest := goal.at
	goal.unit *= HELD_GROW
	goal.tilt = 0.0
	goal.dim = 0.0
	goal.front = cards.size() + 2
	var slot := selection.stand_slot()
	if slot >= 0:
		goal.melt = 1.0
		goal.stiff = STIFF_STAND
		goal.at = pointer + _grab if selection.carried else _above_slot(slot)
	elif card.card_data().is_spell and selection.is_targeting():
		var top := CardMatchLayout.current().hand_top
		var toward := pointer.x if selection.carried else rest.x
		goal.at = Vector2(lerpf(rest.x, toward, AIM_FOLLOW), top + AIM_DROP)
		goal.stiff = STIFF_HELD
	elif selection.carried:
		goal.at = pointer + _grab
		goal.stiff = STIFF_HELD
		goal.swings = true
		goal.ring = maxf(goal.ring, float(selection.armed))
	else:
		goal.at = rest - Vector2(0.0, FLOAT_LIFT + FLOAT_BOB * sin(_clock * FLOAT_BOB_SPEED))
		goal.stiff = STIFF_FLOAT
	return goal


func _above_slot(slot: int) -> Vector2:
	var layout := CardMatchLayout.current()
	var lift := STAND_BODY * layout.row_scale(false)
	return layout.slot_foot(false, slot) - Vector2(0.0, lift)


# --- 動かす ---------------------------------------------------------------


func _process(delta: float) -> void:
	if _screen.state == null or (cards.is_empty() and _trips.is_empty()):
		return
	delta = minf(delta, MAX_DELTA)
	_clock += delta
	var held := picked() if _screen.selection.carried else null
	if held != _was_held:
		_was_held = held
		if held != null:
			_grab = (_motion(held).at - pointer) * GRAB_KEEP
	_grab = _grab.lerp(HELD_OFFSET, 1.0 - exp(-GRAB_EASE * delta))
	var fronts := {}
	for i in cards.size():
		var goal := _goal(i)
		fronts[cards[i]] = goal.front
		_move(cards[i], goal, _slot_of(cards[i]), delta)
	for trip: Trip in _trips.duplicate():
		fronts[trip.card] = cards.size() + 2
		_carry_over(trip, delta)
	_arrange(fronts)


func _slot_of(card: HandCard) -> int:
	return _screen.selection.stand_slot() if card == picked() else -1


func _carry_over(trip: Trip, delta: float) -> void:
	var card := trip.card
	trip.time += delta
	var goal := Goal.new()
	goal.at = _above_slot(trip.slot)
	goal.unit = _rest_unit() * HELD_GROW
	goal.stiff = STIFF_HELD
	var near := card.position.distance_to(goal.at) < TRIP_NEAR
	if card.melt > 0.0 or near or trip.time > TRIP_SECONDS:
		goal.melt = 1.0
	_move(card, goal, trip.slot, delta)
	if card.melt >= 1.0 and trip.done.is_valid():
		_arrive(trip)


func _move(card: HandCard, goal: Goal, slot: int, delta: float) -> void:
	var motion := _motion(card)
	if motion.wait > 0.0:
		motion.wait -= delta
		card.visible = motion.wait <= 0.0
		return
	if motion.at == Vector2.INF:
		motion.at = goal.at
		motion.speed = Vector2.ZERO
		motion.unit = goal.unit
		motion.tilt = goal.tilt
		motion.still = false
	if motion.still and _arrived(card, motion, goal):
		return
	_spring(motion, goal, delta)
	var swing := 0.0
	if goal.swings:
		swing = clampf(motion.speed.x * SWING, -SWING_MAX, SWING_MAX)
	motion.tilt = lerp_angle(motion.tilt, goal.tilt + swing, 1.0 - exp(-TILT_EASE * delta))
	motion.still = _arrived(card, motion, goal)
	if motion.still:
		motion.at = goal.at
		motion.unit = goal.unit
		motion.tilt = goal.tilt
		motion.speed = Vector2.ZERO
		motion.unit_speed = 0.0
	card.position = motion.at
	card.unit = motion.unit
	card.rotation = motion.tilt
	card.open = _toward(card.open, goal.open, OPEN_SPEED, delta)
	card.ring = move_toward(card.ring, goal.ring, delta * RING_SPEED)
	card.dim = move_toward(card.dim, goal.dim, delta * DIM_SPEED)
	_show_note(card, motion, delta)
	_melt(card, goal.melt, slot, delta)
	card.lay()


static func _toward(value: float, goal: float, speeds: Vector2, delta: float) -> float:
	return move_toward(value, goal, delta * (speeds.x if goal > value else speeds.y))


static func _spring(motion: Motion, goal: Goal, delta: float) -> void:
	var steps := maxi(ceili(delta / STEP), 1)
	var dt := delta / steps
	var drag := 2.0 * sqrt(goal.stiff) * DAMPING
	var unit_drag := 2.0 * sqrt(STIFF_UNIT) * UNIT_DAMPING
	for i in steps:
		motion.speed += ((goal.at - motion.at) * goal.stiff - motion.speed * drag) * dt
		motion.at += motion.speed * dt
		var pull := (goal.unit - motion.unit) * STIFF_UNIT
		motion.unit_speed += (pull - motion.unit_speed * unit_drag) * dt
		motion.unit += motion.unit_speed * dt


static func _arrived(card: HandCard, motion: Motion, goal: Goal) -> bool:
	return (
		motion.at.distance_to(goal.at) < REST_GAP
		and motion.speed.length() < REST_SPEED
		and absf(motion.unit - goal.unit) < REST_GAP * 0.02
		and absf(angle_difference(motion.tilt, goal.tilt)) < REST_GAP * 0.02
		and card.open == goal.open
		and card.melt == goal.melt
		and card.ring == goal.ring
		and card.dim == goal.dim
		and card.note_alpha <= 0.0
		and motion.refused <= 0.0
		and goal.melt <= 0.0
	)


## 出せないわけ。持ち上げている間と、押して断られてからしばらく出す。
func _show_note(card: HandCard, motion: Motion, delta: float) -> void:
	motion.refused = maxf(motion.refused - delta, 0.0)
	var shown := card == tugged or motion.refused > 0.0
	card.note_alpha = move_toward(card.note_alpha, float(shown), delta * NOTE_SPEED)


## 札がほどけて器になる / 札へ戻る。器はくぼみに吸い付き、枠を移るあいだは高く浮いて立っている駒を跳び越す。
func _melt(card: HandCard, goal: float, slot: int, delta: float) -> void:
	var before := card.melt
	card.melt = _toward(card.melt, goal, MELT_SPEED, delta)
	if goal > 0.0 and before < MELT_BURST_AT and card.melt >= MELT_BURST_AT:
		_burst(card, MELT_GRAINS)
	if slot < 0:
		return
	var layout := CardMatchLayout.current()
	var foot := layout.slot_foot(false, slot)
	var zoom := layout.row_scale(false)
	var selection: CardMatchSelection = _screen.selection
	var lift := 0.0
	if selection.carried and card == picked():
		foot += ((pointer - foot) * STAND_FOLLOW).limit_length(STAND_REACH)
		lift = STAND_FLOAT * zoom
	if before <= 0.0:
		card.foot = foot
		card.stand_lift = lift
	card.foot = card.foot.lerp(foot, 1.0 - exp(-FOOT_EASE * delta))
	card.stand_height = CardView.BOARD_ART_SIDE * zoom
	if card.melt > HOP_FROM:
		lift += minf(absf(card.foot.x - foot.x) * HOP, HOP_MAX)
	card.stand_lift = lerpf(card.stand_lift, lift, 1.0 - exp(-LIFT_EASE * delta))


## 手前に出す順が変わったときだけ、子を並べ直す。
func _arrange(fronts: Dictionary) -> void:
	var order: Array[HandCard] = cards.duplicate()
	for trip in _trips:
		order.append(trip.card)
	var places := {}
	for i in order.size():
		places[order[i]] = i
	order.sort_custom(
		func(a: HandCard, b: HandCard) -> bool:
			if fronts[a] != fronts[b]:
				return fronts[a] < fronts[b]
			return places[a] < places[b]
	)
	if order == _order:
		return
	_order = order
	for i in order.size():
		move_child(order[i], i)


## 札がそのカードの砂の色の粒になって散る。
func _burst(card: HandCard, count: int) -> void:
	var stage: SandStage = _screen._stage.tools
	if stage.grains == null or not is_visible_in_tree():
		return
	var tone := card.look.palette
	var colors := [tone.sand_hi, tone.sand_mid, tone.accent]
	var how := SandGrains.spray(count, colors, card.half() * 1.5, Vector2(0.0, -30.0))
	how.spread = Vector2(130.0, 120.0)
	how.life = 0.5
	how.gravity = 520.0
	how.size = 3.4
	stage.grains.burst(card.position, how)
