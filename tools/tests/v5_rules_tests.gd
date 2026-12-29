extends RefCounted
## v5.0ルール(MatchState / CardInstance)の検証。砂の動き・手番・出す・戦闘・疲労・コイン・反転権。
## 効果は v5_effect_tests.gd、1戦の通しは v5_playthrough_tests.gd、
## カードの数値の決まり(初期攻撃力は総量未満など)は card_deck_tests.gd。

var _assert: Callable


func run(assert_true: Callable) -> void:
	_assert = assert_true
	_test_lifetime_damage_formula()
	_test_unit_starts_full_health_and_ticks()
	_test_unit_starts_with_initial_attack()
	_test_flip_swaps_health_and_attack()
	_test_damage_removes_sand_from_total()
	_test_opening_hands_and_first_turn_draw()
	_test_play_card_spends_mana_and_fills_slot()
	_test_play_card_cannot_overwrite_an_occupied_slot()
	_test_summoning_sickness_and_quick()
	_test_combat_is_mutual_and_kills_both()
	_test_guard_forces_targeting()
	_test_glass_negates_first_damage()
	_test_pierce_leaks_excess_to_player()
	_test_lifesteal_heals_owner()
	_test_poison_destroys_damaged_unit()
	_test_double_strike_allows_two_attacks()
	_test_fatigue_after_deck_runs_out()
	_test_coin_gives_the_second_player_one_extra_mana()
	_test_flip_right_ignores_the_normal_flip_limit()
	_test_flip_right_has_a_limited_total_and_carries_over_turns()
	_test_flip_right_cannot_be_used_off_turn_or_on_an_empty_slot()


func _card(id: String) -> CardData:
	return CardLibrary.find_by_id(id)


## 同じカードを30枚並べた検証用デッキ。
func _deck_of(id: String) -> Array:
	var cards: Array = []
	for i in MatchState.DECK_SIZE:
		cards.append(_card(id))
	return cards


func _new_match(deck_a_id: String = "sand", deck_b_id: String = "sand") -> MatchState:
	var state := MatchState.new()
	state.start_match(_deck_of(deck_a_id), _deck_of(deck_b_id), MatchState.Side.A, 12345)
	return state


## 検証したい場面を直接作るため、手札の先頭へカードを差し込んでから出す。
func _force_play(state: MatchState, side: int, id: String, slot: int) -> CardInstance:
	var previous_turn: int = state.current_turn
	state.current_turn = side
	state.hand[side].push_front(_card(id))
	state.mana[side] = MatchState.MAX_MANA
	state.play_card(side, 0, slot)
	state.current_turn = previous_turn
	return state.board[side][slot]


func _test_lifetime_damage_formula() -> void:
	var unit := CardInstance.new(_card("sand"))
	unit.health = 5
	unit.attack = 1
	# 体力5・攻撃1 なら 5*1 + 5*4/2 = 15
	_assert.call(unit.lifetime_damage() == 15, "lifetime damage of (5,1) should be 15")
	unit.health = 4
	unit.attack = 1
	_assert.call(unit.lifetime_damage() == 10, "lifetime damage of (4,1) should be 10")


func _test_unit_starts_full_health_and_ticks() -> void:
	var unit := CardInstance.new(_card("sand"))
	_assert.call(
		unit.health == 5 and unit.attack == 0, "unit should start at total health, 0 attack"
	)
	unit.tick()
	_assert.call(unit.health == 4 and unit.attack == 1, "one tick should move one grain of sand")
	_assert.call(unit.total_sand() == 5, "ticking should not change the total")


func _test_unit_starts_with_initial_attack() -> void:
	# .tres から読んだ CardData は書き換えない(Pitfalls.md)。複製に初期攻撃力を持たせる。
	var data := _card("wall").duplicate() as CardData
	data.initial_attack = 3
	var unit := CardInstance.new(data)
	_assert.call(unit.health == 8 and unit.attack == 3, "initial attack should start below")


func _test_flip_swaps_health_and_attack() -> void:
	var unit := CardInstance.new(_card("sand"))
	unit.drop_sand(3)
	unit.flip()
	_assert.call(unit.health == 3 and unit.attack == 2, "flip should swap health and attack")


func _test_damage_removes_sand_from_total() -> void:
	var unit := CardInstance.new(_card("sand"))
	unit.drop_sand(1)
	var dealt := unit.take_damage(2)
	_assert.call(dealt == 2, "take_damage should report the sand that disappeared")
	_assert.call(unit.health == 2 and unit.attack == 1, "damage must not raise attack")
	_assert.call(unit.total_sand() == 3, "damage must shrink the total")


func _test_opening_hands_and_first_turn_draw() -> void:
	var state := _new_match()
	# 先手3枚・後手4枚で配り、先手は自分の1ターン目からドローする(GameDesign.md 2章)。
	_assert.call(state.hand[MatchState.Side.A].size() == 4, "first player draws on turn 1")
	_assert.call(state.hand[MatchState.Side.B].size() == 4, "second player should hold 4 cards")
	state.end_turn()
	_assert.call(state.current_turn == MatchState.Side.B, "turn should pass to the second player")
	_assert.call(state.hand[MatchState.Side.B].size() == 5, "second player draws on their turn")
	state.end_turn()
	_assert.call(state.hand[MatchState.Side.A].size() == 5, "first player draws every turn")


func _test_play_card_spends_mana_and_fills_slot() -> void:
	var state := _new_match()
	state.hand[MatchState.Side.A] = [_card("sand")]
	state.mana[MatchState.Side.A] = 3
	var played := state.play_card(MatchState.Side.A, 0, 0)
	_assert.call(played, "playing a 2-cost card with 3 mana should succeed")
	_assert.call(state.mana[MatchState.Side.A] == 1, "cost should be deducted from mana")
	var unit: CardInstance = state.board[MatchState.Side.A][0]
	_assert.call(unit != null and unit.health == 5, "unit should enter with health = total")
	state.hand[MatchState.Side.A] = [_card("wall")]
	_assert.call(
		not state.play_card(MatchState.Side.A, 0, 1), "playing without enough mana should fail"
	)


func _test_play_card_cannot_overwrite_an_occupied_slot() -> void:
	var state := _new_match()
	_force_play(state, MatchState.Side.A, "sand", 0)
	state.hand[MatchState.Side.A] = [_card("wall")]
	state.mana[MatchState.Side.A] = MatchState.MAX_MANA
	_assert.call(
		not state.play_card(MatchState.Side.A, 0, 0), "playing onto an occupied slot should fail"
	)
	var unit: CardInstance = state.board[MatchState.Side.A][0]
	_assert.call(unit.data.id == "sand", "the existing unit should stay on the slot")
	_assert.call(
		state.graveyard[MatchState.Side.A].is_empty(), "nothing should be sent to the graveyard"
	)
	_assert.call(state.hand[MatchState.Side.A].size() == 1, "the card should stay in hand")
	for slot in range(1, MatchState.BOARD_SIZE):
		_force_play(state, MatchState.Side.A, "sand", slot)
	state.hand[MatchState.Side.A] = [_card("wall")]
	state.mana[MatchState.Side.A] = MatchState.MAX_MANA
	_assert.call(
		not state.can_play(MatchState.Side.A, 0), "a full board should make every card unplayable"
	)


func _test_summoning_sickness_and_quick() -> void:
	var state := _new_match()
	var sand := _force_play(state, MatchState.Side.A, "sand", 0)
	_assert.call(not sand.can_flip(), "a unit played this turn cannot flip")
	_assert.call(not sand.can_attack(), "a unit played this turn cannot attack")
	var dash := _force_play(state, MatchState.Side.A, "dash", 1)
	_assert.call(dash.health == 2 and dash.attack == 2, "quick should drop 2 grains on entry")
	_assert.call(dash.can_attack(), "quick should let the unit attack immediately")


func _test_combat_is_mutual_and_kills_both() -> void:
	var state := _new_match()
	var attacker := _force_play(state, MatchState.Side.A, "sand", 0)
	var defender := _force_play(state, MatchState.Side.B, "sand", 0)
	attacker.summoned_this_turn = false
	attacker.drop_sand(2)
	defender.drop_sand(2)
	# 体力3・攻撃2 同士。互いに2ずつ砂が消える。
	state.attack(MatchState.Side.A, 0, 0)
	_assert.call(attacker.health == 1 and attacker.attack == 2, "the attacker takes damage too")
	_assert.call(defender.health == 1 and defender.attack == 2, "the defender loses sand")
	_assert.call(attacker.total_sand() == 3, "combat must shrink the total")


func _test_guard_forces_targeting() -> void:
	var state := _new_match()
	_force_play(state, MatchState.Side.B, "sand", 0)
	_force_play(state, MatchState.Side.B, "shield", 1)
	var targets := state.attackable_slots(MatchState.Side.B)
	_assert.call(targets == [1], "guard should be the only legal unit target")
	_assert.call(not state.can_attack_player(MatchState.Side.A), "guard should block face damage")


func _test_glass_negates_first_damage() -> void:
	var unit := CardInstance.new(_card("glass"))
	var total: int = unit.data.total_sand
	var first := unit.take_damage(3)
	_assert.call(first == 0 and unit.health == total, "glass should negate the first damage")
	var second := unit.take_damage(3)
	_assert.call(second == 3 and unit.health == total - 3, "glass should only work once")


func _test_pierce_leaks_excess_to_player() -> void:
	var state := _new_match()
	var attacker := _force_play(state, MatchState.Side.A, "drill", 0)
	var defender := _force_play(state, MatchState.Side.B, "sand", 0)
	attacker.summoned_this_turn = false
	attacker.health = 1
	attacker.attack = 5
	defender.health = 2
	defender.attack = 0
	var before: int = state.hp[MatchState.Side.B]
	state.attack(MatchState.Side.A, 0, 0)
	_assert.call(
		state.hp[MatchState.Side.B] == before - 3,
		"pierce should leak attack minus health to the face"
	)


func _test_lifesteal_heals_owner() -> void:
	var state := _new_match()
	var attacker := _force_play(state, MatchState.Side.A, "vamp", 0)
	attacker.summoned_this_turn = false
	attacker.drop_sand(3)
	state.hp[MatchState.Side.A] = 20
	state.attack(MatchState.Side.A, 0, -1)
	_assert.call(state.hp[MatchState.Side.A] == 23, "lifesteal should heal for the damage dealt")
	_assert.call(
		state.hp[MatchState.Side.B] == MatchState.INITIAL_HP - 3, "face damage should land"
	)


func _test_poison_destroys_damaged_unit() -> void:
	var state := _new_match()
	var attacker := _force_play(state, MatchState.Side.A, "poison", 0)
	var defender := _force_play(state, MatchState.Side.B, "wall", 0)
	attacker.summoned_this_turn = false
	attacker.drop_sand(1)
	state.attack(MatchState.Side.A, 0, 0)
	_assert.call(
		state.board[MatchState.Side.B][0] == null, "poison should destroy any unit it damages"
	)


func _test_double_strike_allows_two_attacks() -> void:
	var state := _new_match()
	var unit := _force_play(state, MatchState.Side.A, "twin", 0)
	unit.summoned_this_turn = false
	unit.drop_sand(2)
	state.attack(MatchState.Side.A, 0, -1)
	_assert.call(unit.can_attack(), "double strike should allow a second attack")
	state.attack(MatchState.Side.A, 0, -1)
	_assert.call(not unit.can_attack(), "double strike should stop after two attacks")
	_assert.call(
		state.hp[MatchState.Side.B] == MatchState.INITIAL_HP - 4, "both attacks should land"
	)


func _test_fatigue_after_deck_runs_out() -> void:
	var state := _new_match()
	state.deck[MatchState.Side.A] = []
	state.draw(MatchState.Side.A, 1)
	var before: int = state.hp[MatchState.Side.A]
	state.end_turn()
	_assert.call(
		state.hp[MatchState.Side.A] == before - 1, "an empty deck should cost 1 hp per turn"
	)


## コインは後手だけが1対局に1度使える(GameDesign.md 2章の手番補正)。
func _test_coin_gives_the_second_player_one_extra_mana() -> void:
	var state := MatchState.new()
	state.start_match(_deck_of("sand"), _deck_of("sand"), MatchState.Side.A, 999, true)
	_assert.call(
		not state.coin_available[MatchState.Side.A], "the first player should not hold a coin"
	)
	_assert.call(state.coin_available[MatchState.Side.B], "the second player should hold a coin")
	_assert.call(not state.use_coin(MatchState.Side.B), "the coin cannot be used off-turn")
	state.end_turn()
	var before: int = state.mana[MatchState.Side.B]
	_assert.call(state.use_coin(MatchState.Side.B), "the coin should be usable on your own turn")
	_assert.call(
		state.mana[MatchState.Side.B] == before + MatchState.COIN_MANA, "the coin should add mana"
	)
	_assert.call(not state.use_coin(MatchState.Side.B), "the coin should only work once")


## 反転権(GameDesign.md 2章)は通常の反転の制限(1体1ターン1回・出したターンは不可)を
## 無視し、敵味方どちらの駒も対象に取れる。
func _test_flip_right_ignores_the_normal_flip_limit() -> void:
	var state := _new_match()
	var mine: CardInstance = _force_play(state, MatchState.Side.A, "sand", 0)
	mine.drop_sand(1)
	var foe: CardInstance = _force_play(state, MatchState.Side.B, "sand", 0)
	foe.drop_sand(1)
	_assert.call(not mine.can_flip(), "a unit played this turn cannot use the normal flip")
	_assert.call(
		state.use_flip_right(MatchState.Side.A, MatchState.Side.A, 0),
		"flip right should ignore summoning sickness"
	)
	_assert.call(mine.health == 1 and mine.attack == 4, "flip right should swap health and attack")
	_assert.call(
		state.use_flip_right(MatchState.Side.A, MatchState.Side.B, 0),
		"flip right should be usable on an enemy unit even outside the normal target rules"
	)
	_assert.call(foe.health == 1 and foe.attack == 4, "flip right should flip an enemy unit too")


## 反転権の総回数は先手・後手で異なり、使い切ったら止まり、ターンをまたいでも回復しない。
func _test_flip_right_has_a_limited_total_and_carries_over_turns() -> void:
	var state := _new_match()
	_assert.call(
		int(state.flip_right_remaining[MatchState.Side.A]) == MatchState.FLIP_RIGHT_FIRST,
		"the first player should start with the first-player total"
	)
	_assert.call(
		int(state.flip_right_remaining[MatchState.Side.B]) == MatchState.FLIP_RIGHT_SECOND,
		"the second player should start with the second-player total"
	)
	var mine: CardInstance = _force_play(state, MatchState.Side.A, "sand", 0)
	mine.drop_sand(1)
	var used := 0
	while (
		int(state.flip_right_remaining[MatchState.Side.A]) > 0
		and used <= MatchState.FLIP_RIGHT_FIRST
	):
		_assert.call(
			state.use_flip_right(MatchState.Side.A, MatchState.Side.A, 0),
			"flip right should be usable while a charge remains"
		)
		used += 1
	_assert.call(
		used == MatchState.FLIP_RIGHT_FIRST,
		"the total number of charges used should match the starting total"
	)
	_assert.call(
		not state.use_flip_right(MatchState.Side.A, MatchState.Side.A, 0),
		"flip right should not work once all charges are spent"
	)
	state.end_turn()
	_assert.call(
		int(state.flip_right_remaining[MatchState.Side.A]) == 0,
		"charges should not refill when the turn changes"
	)


## 反転権は自分の手番でしか使えず、空き枠を対象に取れない。
func _test_flip_right_cannot_be_used_off_turn_or_on_an_empty_slot() -> void:
	var state := _new_match()
	_force_play(state, MatchState.Side.A, "sand", 0)
	_assert.call(
		not state.use_flip_right(MatchState.Side.B, MatchState.Side.A, 0),
		"flip right should require it to be your own turn"
	)
	_assert.call(
		not state.use_flip_right(MatchState.Side.A, MatchState.Side.A, 1),
		"flip right should not work on an empty slot"
	)
	_assert.call(
		MatchAction.apply(state, MatchAction.flip_right(MatchState.Side.A, MatchState.Side.A, 0)),
		"MatchAction should route flip_right to the board"
	)
