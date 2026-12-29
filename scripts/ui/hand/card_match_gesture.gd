class_name CardMatchGesture
extends RefCounted
## 指の動きを読み取り、選択と手へ変える(GameDesign.md 9章「操作」・Architecture.md 10.25節)。
## 触れる=読める / 持ち上げる=離したら何が起こるか見える / 離す=決まる / 元へ戻す=やめる。
##
## 何を選んでいるかは `CardMatchSelection` へ書き、札の姿は `CardMatchHand` がそこから決める。
## 自分の駒を引く操作は `CardMatchPull`、押して決める側の分岐は `CardMatchTouch` が持つ。

enum Press { NONE, CARD, SLOT }

## 持ち上げたと見なす動き。上向き(横の動きに対する比)なら持ち、横向きならなぞって読む。
const LIFT_SLACK := 13.0
const LIFT_LEAN := 0.45
const BROWSE_LEAN := 1.2
const BROWSE_SPEED := 180.0
## 押してからこの長さのうちに手札を出たら、横へ流れていても、押した札を持ったと見なす(途中の札を持たないように)。
const SWIPE_SECONDS := 0.45
const SPEED_EASE := 26.0
## 押して離しただけと見なす動きと長さ。
const TAP_SLACK := 12.0
const TAP_SECONDS := 0.27
## 駒の上にとどまってから、脇に札を立てるまで。
const READ_WAIT := 0.22
## 手札の上端から、これだけ上が砂丘の側。戻るときは少し深く戻ってから替わる(境目で揺れないように)。
const LEAVE_HAND := 14.0
const LEAVE_GRIP := 8.0
const BACK_TO_HAND := 4.0
const BACK_TO_DUNE := 40.0
## いまの枠へ吸い付く量。
const SLOT_STICK := 22.0
## 対象を取る札は、器の胸より上を相手へ向けて運ばれている間、立つ枠を変えない(斜めに狙っても隣へずれないように)。
const AIM_HEIGHT := 60.0
const AIM_SPEED := 160.0
## 枠に触れたと見なす範囲。足元から上と、名前までの全体の高さ。
const BODY_ABOVE := 138.0
const BODY_HEIGHT := 180.0
const BUZZ_GRAB := 8
const BUZZ_SLOT := 6

## 指(カーソル)の位置。
var pointer := Vector2.ZERO

var _screen: Control
var _press := Press.NONE
var _press_at := Vector2.ZERO
var _press_time := 0.0
var _card: HandCard
## 指を下ろした札。なぞると `_card` は隣へ移るが、こちらは変わらない。
var _first_card: HandCard
var _lifted := false
var _browsing := false
var _speed := Vector2.ZERO
var _last := Vector2.ZERO
## カーソルが乗っている駒と、とどまっている秒数。
var _over := {}
var _over_time := 0.0
## 置いた・動かした直後の枠。指がいちど離れるまで、読む札を開かない。
var _quiet := {}
## 対象選択で、いま指している相手。
var _target := {}
var _aiming := false
var _lit_cost := 0


func _init(screen: Control) -> void:
	_screen = screen


# --- 受け口 ---------------------------------------------------------------


## 札・駒・空き枠の上か。
func covers(point: Vector2) -> bool:
	if _screen.state == null:
		return false
	return _screen._hand.index_at(point) >= 0 or not slot_at(point).is_empty()


func press() -> void:
	_press_at = pointer
	_press_time = 0.0
	_speed = Vector2.ZERO
	_last = pointer
	_lifted = false
	_browsing = false
	var hand: CardMatchHand = _screen._hand
	var selection: CardMatchSelection = _screen.selection
	var index := hand.index_at(pointer)
	if index >= 0:
		_press = Press.CARD
		_card = hand.cards[index]
		_first_card = _card
		if not selection.is_empty() and not selection.is_hand_selection():
			put_back()
		_read(_card)
		return
	var at := slot_at(pointer)
	if at.is_empty():
		return
	_press = Press.SLOT
	if unit_at(pointer).is_empty() and selection.is_empty():
		_screen._stage.puff(pointer)
	if at.side == _screen.my_side and _screen.state.board[at.side][at.slot] != null:
		hurry()
		if _screen._my_turn() and (selection.is_empty() or selection.is_board_selection()):
			_screen._pull.grip(at.slot, pointer)


func release() -> void:
	var was := _press
	_press = Press.NONE
	match was:
		Press.CARD:
			_release_card()
		Press.SLOT:
			_release_slot()


## 押している・持っている・引いているものを全部やめる(手番の移り・Esc・右クリック)。描き直しは呼び出し側がする。
func let_go() -> bool:
	var held: bool = _press != Press.NONE and (_lifted or _screen._pull.active())
	_press = Press.NONE
	_lifted = false
	_screen._hand.tugged = null
	_screen._pull.let_go()
	if _screen.selection.carried:
		_screen._pointer.cancel_selection()
		held = true
	return held


## 決めずにやめて、描き直す(指を付けたまま別の窓へ移ったとき・通知などに指を取られたとき)。
func abandon() -> void:
	if holding() and let_go():
		_screen.refresh()


## 札・駒・反転権の粒のどれかを、指に付けているか。
func holding() -> bool:
	return _screen.selection.carried or _screen._pull.active() or _screen._hand.tugged != null


## いまの枠では、指がいちど離れるまで読む札を開かない(自分の1手が決まった直後。
## 出した駒・狙った相手の隣を、開いた札で隠さないため)。
func hush() -> void:
	_quiet = slot_at(pointer) if _screen.state != null else {}
	_over_time = 0.0


# --- 指の下にあるもの -----------------------------------------------------


## 指の下の枠。{"side", "slot"}。無ければ空。
func slot_at(point: Vector2) -> Dictionary:
	for side: int in [MatchState.other_side(_screen.my_side), _screen.my_side]:
		for slot in MatchState.BOARD_SIZE:
			if body_of(side, slot).has_point(point):
				return {"side": side, "slot": slot}
	return {}


## 指の下の駒。空き枠なら空。
func unit_at(point: Vector2) -> Dictionary:
	var at := slot_at(point)
	if at.is_empty() or _screen.state.board[at.side][at.slot] == null:
		return {}
	return at


## 器と名前を合わせた、指で触れる範囲。
func body_of(side: int, slot: int) -> Rect2:
	var layout := CardMatchLayout.current()
	var opponent: bool = side != _screen.my_side
	var foot := layout.slot_foot(opponent, slot)
	var pitch := layout.row_pitch(opponent)
	var zoom := layout.row_scale(opponent)
	return Rect2(foot.x - pitch * 0.5, foot.y - BODY_ABOVE * zoom, pitch, BODY_HEIGHT * zoom)


func on_face() -> bool:
	return (_screen.foe_bar as Control).get_global_rect().has_point(pointer)


## いちばん近い空き枠。
func _free_slot() -> int:
	var layout := CardMatchLayout.current()
	var best := -1
	var near := INF
	for slot in MatchState.BOARD_SIZE:
		if _screen.state.board[_screen.my_side][slot] != null:
			continue
		var gap := absf(layout.slot_foot(false, slot).x - pointer.x)
		if slot == _screen.selection.landing:
			gap -= SLOT_STICK
		if gap < near:
			near = gap
			best = slot
	return best


# --- 毎コマ ---------------------------------------------------------------


func tick(delta: float) -> void:
	if _screen.state == null:
		return
	_press_time += delta
	if delta > 0.0:
		var now := (pointer - _last) / delta
		_speed = _speed.lerp(now, 1.0 - exp(-SPEED_EASE * delta))
	_last = pointer
	_screen._hand.pointer = pointer
	if _screen.selection.holds_card() and _screen.selection.carried:
		_follow()
	elif _press == Press.CARD:
		_touch_card()
	elif _press == Press.SLOT:
		_screen._pull.pull(pointer)
	_hover()
	_read_piece(delta)
	_aim()
	_light_cost()
	_shape_cursor()


## 押している札。なぞれば隣を読み、上へ抜ければ持つ。
func _touch_card() -> void:
	var hand: CardMatchHand = _screen._hand
	if hand.tugged != null:
		return
	# 持っていた札が、手番の移りなどで先に手を離れた。
	if _lifted or not hand.cards.has(_card):
		_press = Press.NONE
		return
	if _lifts():
		if _press_time < SWIPE_SECONDS and hand.cards.has(_first_card):
			_card = _first_card
		_pick_up()
		return
	if _browsing:
		var index := hand.index_at(pointer)
		if index >= 0:
			_card = hand.cards[index]
		_read(_card if index >= 0 else null)


## 札を持ち上げたか。動き出しの向きで決める。なぞっている途中でも、上へ抜ければ持つ。
func _lifts() -> bool:
	if not _screen.is_interactive() or _screen.state.is_match_over():
		return false
	if pointer.y < CardMatchLayout.current().hand_top - LEAVE_GRIP:
		return true
	var pull := pointer - _press_at
	if not _browsing:
		if pull.length() < LIFT_SLACK:
			return false
		if -pull.y > absf(pull.x) * LIFT_LEAN:
			return true
		_browsing = true
	return -_speed.y > absf(_speed.x) * BROWSE_LEAN and -_speed.y > BROWSE_SPEED


func _pick_up() -> void:
	var hand: CardMatchHand = _screen._hand
	_lifted = true
	hurry()
	_read(null)
	SoundBank.play(SoundBank.Sfx.BUTTON)
	buzz(BUZZ_GRAB)
	var index := hand.index_of(_card)
	var why: String = _screen.touch.why_not(index)
	if not why.is_empty() or not _screen._tutorial.gate_hand_select(index):
		_card.note = why
		hand.tugged = _card
		return
	_screen._reader.hide_now()
	_screen.selection.carry(index)
	_screen.refresh()


## 持っている札が指に付いてくる間。
func _follow() -> void:
	if _press != Press.CARD:
		put_back()
		return
	var selection: CardMatchSelection = _screen.selection
	var layout := CardMatchLayout.current()
	if selection.is_targeting():
		var line := layout.hand_top - BACK_TO_HAND
		if selection.slot >= 0:
			line = layout.rail_rect.end.y + BACK_TO_DUNE
		if pointer.y < line:
			return
		selection.carry(selection.hand_index)
		_screen.refresh()
	var above := pointer.y < layout.hand_top - LEAVE_HAND
	if _screen._hand.picked().card_data().is_spell:
		_carry_spell(above)
	else:
		_carry_hourglass(above, layout)


func _carry_spell(above: bool) -> void:
	var selection: CardMatchSelection = _screen.selection
	var index := selection.hand_index
	if CardMatchEffectTarget.aims(_screen.state, _screen.my_side, _data(index)):
		if above:
			selection.await_target(index, -1)
			_screen.refresh()
		return
	if above == selection.armed:
		return
	selection.armed = above
	if above:
		buzz(BUZZ_SLOT)
		_screen._forecast.show_cast(index)
	else:
		_screen._forecast.clear()


## 砂丘の上では、いちばん近い空き枠に器で立つ。手番の板を越えたら、そのまま相手を狙う。
func _carry_hourglass(above: bool, layout: CardMatchLayout) -> void:
	var selection: CardMatchSelection = _screen.selection
	var index := selection.hand_index
	var aims := CardMatchEffectTarget.aims(_screen.state, _screen.my_side, _data(index))
	var slot := _free_slot() if above else -1
	if aims and selection.landing >= 0:
		var chest := (
			layout.slot_foot(false, selection.landing).y - AIM_HEIGHT * layout.row_scale(false)
		)
		if pointer.y < chest and _speed.y < -AIM_SPEED:
			slot = selection.landing
	if slot != selection.landing:
		selection.landing = slot
		_screen._forecast.clear()
		_screen._targets.relight()
		if slot >= 0:
			_screen._stage.puff(layout.slot_foot(false, slot))
			SoundBank.play(SoundBank.Sfx.HOVER)
			buzz(BUZZ_SLOT)
			if not aims:
				_screen._forecast.show_play(index, slot)
	if slot >= 0 and aims and pointer.y < layout.rail_rect.position.y:
		selection.await_target(index, slot)
		_screen.refresh()


func _data(index: int) -> CardData:
	var state: MatchState = _screen.state
	var side: int = _screen.my_side
	return CardCastRules.acting_card(state, side, MatchDeckTop.card_at(state, side, index))


# --- 離す -----------------------------------------------------------------


func _release_card() -> void:
	var hand: CardMatchHand = _screen._hand
	var lifted := _lifted
	_lifted = false
	if hand.tugged != null:
		hand.tugged = null
		return
	if _screen.selection.holds_card() and _screen.selection.carried:
		_drop_card()
		return
	if TouchInput.active:
		_read(null)
	var still := pointer.distance_to(_press_at) < TAP_SLACK and _press_time < TAP_SECONDS
	if still and not lifted and hand.cards.has(_card):
		_screen.touch.on_hand_tapped(hand.index_of(_card))


func _drop_card() -> void:
	var selection: CardMatchSelection = _screen.selection
	var aimed := _target
	selection.carried = false
	if not _screen._my_turn():
		put_back()
		return
	if selection.is_targeting():
		if not aimed.is_empty():
			_screen.touch.choose_target(aimed.side, aimed.slot)
			return
		# 置いたまま、狙いを選ぶのを待つ。
		if selection.slot >= 0:
			_screen._stage.puff(CardMatchLayout.current().slot_foot(false, selection.slot))
			SoundBank.play(SoundBank.Sfx.PLACE)
			_screen.refresh()
			return
	elif selection.armed:
		_screen._spell.release(selection.hand_index)
		return
	elif selection.landing >= 0:
		_screen.touch.play_at(selection.landing)
		return
	put_back()


func _release_slot() -> void:
	if _screen._pull.release():
		return
	if _screen.selection.is_targeting() and not _target.is_empty():
		_screen.touch.choose_target(_target.side, _target.slot)
		return
	var at := slot_at(pointer)
	if not at.is_empty() and at == slot_at(_press_at):
		_screen.touch.on_slot_tapped(at.side, at.slot)


## 使わずに手札へ戻す。
func put_back() -> void:
	_screen._pointer.cancel_selection()
	_screen.refresh()


## 前の手の演出が残っていれば、終わりまで進める(自分の番だけ)。
func hurry() -> void:
	if not _screen.is_interactive() or _screen.state.current_turn != _screen.my_side:
		return
	if _screen.strike_busy() or _screen.effects.placing():
		CardMatchFastForward.run(_screen)


static func buzz(milliseconds: int) -> void:
	if TouchInput.active:
		Input.vibrate_handheld(milliseconds)


# --- 読む -----------------------------------------------------------------


func _read(card: HandCard) -> void:
	var hand: CardMatchHand = _screen._hand
	if hand.reading == card:
		return
	hand.reading = card
	if card != null:
		SoundBank.play(SoundBank.Sfx.HOVER)


## 押していない間、カーソルの下の札と駒が返事をする。タッチには無い。
func _hover() -> void:
	var over := {}
	if _press == Press.NONE and not TouchInput.active and _on_surface():
		var hand: CardMatchHand = _screen._hand
		var index := hand.index_at(pointer)
		_read(hand.cards[index] if index >= 0 else null)
		if index < 0:
			over = slot_at(pointer)
	elif _press == Press.NONE:
		_read(null)
	if _press == Press.SLOT:
		over = _over
	if over == _over:
		return
	if not _over.is_empty():
		(_screen.view_at(_over.side, _over.slot) as CardView).hover(false)
	_over = over
	_over_time = 0.0
	_screen._targets.on_left()
	var aimed := CardMatchSelection.FACE if on_face() else CardMatchSelection.NO_HOVER
	if not over.is_empty():
		aimed = CardMatchSelection.NO_HOVER
		var view: CardView = _screen.view_at(over.side, over.slot)
		view.hover(true)
		_screen._targets.on_hovered(view)
		if over.side != _screen.my_side:
			aimed = over.slot
	_screen._pointer.set_hover_target(aimed)


func _on_surface() -> bool:
	return _screen.get_viewport().gui_get_hovered_control() == _screen._surface


## 駒の上にとどまると(タッチは押さえると)、脇に札が立つ。
func _read_piece(delta: float) -> void:
	var at := _over
	if TouchInput.active:
		at = slot_at(_press_at) if _press == Press.SLOT else {}
	# 引いている間は、行き先を札で隠さない。
	if not _screen._pull.rests(pointer):
		at = {}
	if not _quiet.is_empty() and slot_at(pointer) != _quiet:
		_quiet = {}
	var reader: CardMatchReader = _screen._reader
	if at.is_empty() or at == _quiet or _screen.state.board[at.side][at.slot] == null:
		reader.leave_unit()
		_over_time = 0.0
		return
	_over_time += delta
	if _over_time > READ_WAIT or reader.reads_unit():
		reader.show_unit(at.side, at.slot)


# --- 狙う -----------------------------------------------------------------


## 対象選択の間、指が狙える相手の上にあるかを見て、身構え・矢印・予測を返す。
func _aim() -> void:
	var selection: CardMatchSelection = _screen.selection
	var arrow: CardDragArrow = _screen.drag_arrow
	if not selection.is_targeting() or selection.is_ally_stage():
		if _aiming:
			_aiming = false
			_target = {}
			arrow.end()
		if selection.is_ally_stage():
			_screen._targets.ally.point(slot_at(pointer))
		elif selection.is_turn_end():
			_screen._turn_pick.point(slot_at(pointer))
		return
	# タッチでは、指を離している間に向ける先が無い。
	var live := _press != Press.NONE or not TouchInput.active
	if live and not arrow.is_active():
		arrow.begin(_arrow_from())
	elif not live:
		arrow.end(true)
	_aiming = true
	arrow.from = _arrow_from()
	var found := _target_at() if live else {}
	if found == _target:
		return
	_target = found
	_screen._targets.on_left()
	_screen.foe_bar.aimed = found.get("slot", 0) < 0
	_screen._forecast.clear()
	if found.is_empty():
		arrow.set_aim(false)
		return
	buzz(BUZZ_GRAB)
	SoundBank.play(SoundBank.Sfx.HOVER)
	if found.slot < 0:
		arrow.set_aim(true, _screen.foe_bar.hp_badge_global_center())
	else:
		var view: CardView = _screen.view_at(found.side, found.slot)
		view.brace = true
		arrow.set_aim(true, CardFlipBeam.unit_center(view))
	_screen._forecast.show_aim(selection, _screen._targets.ally.card(), found)


func _arrow_from() -> Vector2:
	var selection: CardMatchSelection = _screen.selection
	if selection.slot >= 0:
		var layout := CardMatchLayout.current()
		var rise := CardMatchHand.STAND_BODY * layout.row_scale(false)
		return layout.slot_foot(false, selection.slot) - Vector2(0.0, rise)
	var card: HandCard = _screen._hand.picked()
	if card == null:
		return pointer
	return card.position - Vector2(0.0, card.half().y)


func _target_at() -> Dictionary:
	var foe := MatchState.other_side(_screen.my_side)
	if on_face():
		return {"side": foe, "slot": -1} if _screen.foe_bar.targetable else {}
	var at := slot_at(pointer)
	if at.is_empty() or not (_screen.view_at(at.side, at.slot) as CardView).selected:
		return {}
	return at


## 自分が動かせるものの上だけ、カーソルを指の形にする。
func _shape_cursor() -> void:
	var usable := false
	if _screen.is_interactive() and _screen._my_turn():
		var at := slot_at(pointer)
		var mine: bool = at.get("side", -1) == _screen.my_side and not unit_at(pointer).is_empty()
		var lit: bool = not at.is_empty() and _screen.view_at(at.side, at.slot).selected
		usable = mine or lit or _screen._hand.index_at(pointer) >= 0
	_screen._surface.mouse_default_cursor_shape = (
		Control.CURSOR_POINTING_HAND if usable else Control.CURSOR_ARROW
	)


## 触れている・持っている札のコストぶん、マナの粒を光らせる。
func _light_cost() -> void:
	var hand: CardMatchHand = _screen._hand
	var card := hand.picked() if hand.picked() != null else hand.reading
	var cost := card.look.cost if card != null else 0
	if cost != _lit_cost:
		_lit_cost = cost
		_screen._own_bar.highlight_cost(cost)
