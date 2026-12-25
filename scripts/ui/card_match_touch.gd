class_name CardMatchTouch
extends RefCounted
## 押して決める側の分岐と、攻撃の適用(GameDesign.md 9章「操作」)。
##
## 指の動きは `CardMatchGesture` / `CardMatchPull` が読み取り、**引いて決める側も最後はここの同じ関数を通す**。
## 実際の適用は `MatchState` へ、対象選択の段取りは `CardMatchSpell` / `CardMatchEffectTarget` /
## `CardMatchFlipRight` へ渡す。

const FOE_TURN := "相手のターン"
const SHORT := "マナが%d足りない"
const NO_ROOM := "置く場所がない"
const UNUSABLE := "いまは使えない"

var _screen: Control


func _init(screen: Control) -> void:
	_screen = screen


## 手札の1枚を使えないわけ。使えるなら空。
func why_not(index: int) -> String:
	var state: MatchState = _screen.state
	var side: int = _screen.my_side
	if not _screen.is_interactive() or state.current_turn != side:
		return FOE_TURN
	var card := MatchDeckTop.card_at(state, side, index)
	var short: int = state.play_cost(side, card) - state.mana[side]
	if short > 0:
		return SHORT % short
	if not card.is_spell and not state.board[side].has(null):
		return NO_ROOM
	return "" if state.can_play(side, index) or state.can_cast(side, index) else UNUSABLE


## 出せる札・攻撃・反転のどれも残っていないか。コインと反転権は数えない(使わずに終える手がふつうのため)。
func nothing_left() -> bool:
	var state: MatchState = _screen.state
	var side: int = _screen.my_side
	for i in MatchDeckTop.playable_hand(state, side).size():
		if state.can_play(side, i) or state.can_cast(side, i):
			return false
	for slot in MatchState.BOARD_SIZE:
		var unit: CardInstance = state.board[side][slot]
		if unit != null and (unit.can_attack() or state.can_flip(side, slot)):
			return false
	return true


## 手札の札を押して離した。砂時計は手から浮いて枠を待つ。砂術は運ばないと撃てない。
func on_hand_tapped(index: int) -> void:
	if not _screen.is_interactive() or _screen.state.is_match_over():
		return
	if _screen.selection.is_hand(index):
		_screen._gesture.put_back()
		return
	var why := why_not(index)
	if not why.is_empty():
		_refuse(index, why)
		return
	if not _screen._my_turn() or not _screen.state.can_play(_screen.my_side, index):
		return
	if not _screen._tutorial.gate_hand_select(index):
		return
	SoundBank.play(SoundBank.Sfx.BUTTON)
	_screen.selection.select_hand(index)
	_screen.refresh()


## 出せない札を押した: 札が首を振ってわけを出し、マナが足りないなら足りない粒を赤く光らせる。
func _refuse(index: int, why: String) -> void:
	var hand: CardMatchHand = _screen._hand
	SoundBank.play(SoundBank.Sfx.BUTTON)
	hand.refuse(hand.cards[index], why)
	if _screen.state.current_turn == _screen.my_side:
		var card := MatchDeckTop.card_at(_screen.state, _screen.my_side, index)
		_screen._own_bar.flash_short(_screen.state.play_cost(_screen.my_side, card))


## 場の枠を押して離した。
func on_slot_tapped(side: int, slot: int) -> void:
	if not _screen._my_turn():
		return
	var selection: CardMatchSelection = _screen.selection
	var own: bool = side == _screen.my_side
	var empty: bool = _screen.state.board[side][slot] == null
	if selection.is_flip_right():
		if _screen._tutorial.gate_flip_right_target(side, slot):
			_screen._flip_right.use_at(side, slot)
	elif selection.is_ally_stage():
		_screen._targets.ally.press(side, slot)
	elif selection.is_turn_end():
		_screen._turn_pick.press(side, slot)
	elif selection.is_targeting():
		_tap_target(side, slot)
	elif selection.is_hand_selection():
		# 上書き設置は行わないため、埋まっている枠は選べない。
		if own and empty:
			play_at(slot)
	elif own:
		_tap_own(slot, empty)
	elif selection.is_board_selection() and not refuse_target(selection.slot, slot):
		attack(selection.slot, slot)


## 自分の駒を押すと選び、もう一度押す・空き枠を押すとやめる。
func _tap_own(slot: int, empty: bool) -> void:
	var selection: CardMatchSelection = _screen.selection
	if empty or (selection.is_board_selection() and selection.slot == slot):
		_screen._pointer.cancel_selection()
	elif _screen._tutorial.gate_board_select(slot):
		selection.select_board(slot)
	_screen.refresh()


## 対象選択中に枠を押した。条件を満たさない駒は光らせておらず、押しても何も起きない(選択は保つ)。
func _tap_target(side: int, slot: int) -> void:
	var state: MatchState = _screen.state
	var card := CardCastRules.acting_card(
		state,
		_screen.my_side,
		MatchDeckTop.card_at(state, _screen.my_side, _screen.selection.hand_index)
	)
	var wanted := CardMatchEffectTarget.side_for(card, _screen.my_side)
	if side == wanted and CardMatchEffectTarget.can_target(state, card, side, slot):
		choose_target(side, slot)
	elif side == _screen.my_side and (side != wanted or state.board[side][slot] == null):
		_screen._gesture.put_back()


## 対象が決まった。`slot` が -1 なら相手の本体。置く枠を持たないものは砂術。
func choose_target(side: int, slot: int) -> void:
	if _screen.selection.slot < 0:
		_screen._spell.choose(side, slot)
	else:
		_screen._effect_target.confirm(side, slot)


## 守護がいて狙えない駒を押した(GameDesign.md 9章): その駒が首を振り、守護の駒の輪が明滅する。
## 返事をしたら true。攻撃できない理由が守護でないとき(攻撃済みなど)は何も返さない。
func refuse_target(slot: int, target_slot: int) -> bool:
	var state: MatchState = _screen.state
	var my_side: int = _screen.my_side
	var attacker: CardInstance = state.board[my_side][slot]
	if (
		attacker == null
		or not attacker.can_attack()
		or state.can_attack(my_side, slot, target_slot)
	):
		return false
	var foe := MatchState.other_side(my_side)
	if state.board[foe][target_slot] == null:
		return false
	RefuseShake.play_in_place(_screen.view_at(foe, target_slot))
	for guard_slot in MatchState.BOARD_SIZE:
		var unit: CardInstance = state.board[foe][guard_slot]
		if unit != null and unit.has_keyword(CardEnums.Keyword.GUARD):
			_screen.view_at(foe, guard_slot).blink_guard()
	return true


## 自分の駒で攻撃する。`target_slot` が -1 なら相手の本体。攻撃できなければ false。
func attack(slot: int, target_slot: int) -> bool:
	if slot < 0 or not _screen._my_turn():
		return false
	if not _screen.state.can_attack(_screen.my_side, slot, target_slot):
		return false
	if not _screen._tutorial.gate_attack_target(target_slot):
		return false
	# **ここで `_screen.refresh()` を呼んではいけない。**攻撃は `_perform()` の中で
	# `CardMatchStrike` が演出を組み、盤面の再同期(`refresh()`)は演出が当たって
	# 台座へ戻りきった `on_strike_finished()` まで自然に遅延される。ここで
	# 即座に呼び直すと、`MatchAction.apply()` で既に更新済みの盤面(破壊された駒が
	# `null` になった状態)を演出の最中に読み直してしまい、**攻撃側・防御側の
	# どちらも、実際に当たるより前に消えて見える**(実際にこれで踏んだ)。
	_screen._perform(MatchAction.attack(_screen.my_side, slot, target_slot))
	_screen.selection.clear()
	_screen._reader.hide_now()
	return true


## 相手の体力の溝を押した。
func on_face_pressed() -> void:
	var selection: CardMatchSelection = _screen.selection
	if selection.is_ally_stage():
		_screen._targets.ally.back()
	elif selection.is_targeting():
		if _screen.foe_bar.targetable:
			choose_target(MatchState.other_side(_screen.my_side), -1)
	elif selection.is_board_selection():
		attack(selection.slot, -1)


## 選んだ札を枠へ出す。1体を対象に取る設置効果は、出す前に対象を選ばせる(GameDesign.md 9章)。
## 対象がいなければそのまま出す(`CardMatchEffectTarget` が判断する)。
func play_at(slot: int) -> void:
	_screen._effect_target.begin(_screen.selection.hand_index, slot)
