class_name MatchCardPlay
extends RefCounted
## 手札のカードを使う手の解決(場に出す・砂術を撃つ。GameDesign.md 3章・6章)。
## 使えるか・いくら払うかの問い合わせ(`can_play()` / `can_cast()` / `play_cost()`)は `MatchState` が持つ。
## 状態を持たず、対局は引数で受け取る(参照を持つと、対局の写しを作るたびに持ち合いの後始末が要るため)。


## 場に出す(`MatchState.play_card()` の本体)。
static func play(
	state: MatchState, side: int, hand_index: int, slot: int, target: Dictionary
) -> bool:
	if not state.can_play(side, hand_index):
		return false
	if slot < 0 or slot >= MatchState.BOARD_SIZE:
		return false
	if state.board[side][slot] != null:
		return false
	var card := MatchDeckTop.card_at(state, side, hand_index)
	state.mana[side] -= state.play_cost(side, card)
	_take_card(state, side, hand_index)
	state.mana_changed.emit(side, state.mana[side], state.max_mana[side])
	var unit := CardInstance.new(card)
	if unit.has_keyword(CardEnums.Keyword.QUICK):
		unit.summoned_this_turn = false
	state.board[side][slot] = unit
	state.unit_played.emit(side, slot)
	state.board_changed.emit(side)
	state._fire(side, unit, CardEnums.Trigger.ON_PLAY, target)
	# 持ち場を入れ替えて去った駒(トレイター)は、出たことにならない。
	if state.board[side][slot] == unit:
		CardPourSandEffects.fire_entered(state, side, slot)
	state._cleanup_dead()
	return true


## 砂術を撃つ(`MatchState.cast_spell()` の本体)。
static func cast(state: MatchState, side: int, hand_index: int, target: Dictionary) -> bool:
	if not state.can_cast(side, hand_index):
		return false
	var card := MatchDeckTop.card_at(state, side, hand_index)
	state.mana[side] -= state.play_cost(side, card)
	_take_card(state, side, hand_index)
	state.mana_changed.emit(side, state.mana[side], state.max_mana[side])
	state.graveyard[side].append(card)
	state.spell_cast.emit(side, card)
	# 盤面に置かない CardInstance をその場で作って既存の解決経路へ流す。
	# _slot_of() が -1 を返すため、光の筋の出どころは陣地側になる(余砂と同じ)。
	state._fire(side, CardInstance.new(card), CardEnums.Trigger.ON_PLAY, target)
	state._cleanup_dead()
	fire_own_spell(state, side)
	CardPeekEffects.fire_foe_spell(state, side, card)
	return true


## 自分の砂術に反応する駒(詠砂の刻)を、砂術を解決し終えた後に発火する。
static func fire_own_spell(state: MatchState, side: int) -> void:
	for unit in state.units(side):
		if not unit.is_dead() and not unit.effects_for(CardEnums.Trigger.ON_OWN_SPELL).is_empty():
			state._fire(side, unit, CardEnums.Trigger.ON_OWN_SPELL, {})
	state._cleanup_dead()


## `MatchDeckTop.playable_hand()` の位置の札を取り出す。山札の一番上なら山札から抜く(空になれば疲労の印を立てる)。
static func _take_card(state: MatchState, side: int, index: int) -> void:
	if index < state.hand[side].size():
		state.hand[side].remove_at(index)
	else:
		MatchDeckTop.take_top(state, side)
	state.hand_changed.emit(side)
