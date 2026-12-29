extends RefCounted
## だれが1体を選ぶか(GameDesign.md 6章)の検証。札の文・ターン終了の前の選択・ランダムな効果の予測。

const A := MatchState.Side.A
const B := MatchState.Side.B
const RANDOM_WORD := "ランダム"
const SEEDS := 24
## 1体を選んでよい時。ほかは相手のターンにも起こる。
const CHOOSABLE := [CardEnums.Trigger.ON_PLAY, CardEnums.Trigger.ON_TURN_END]

var _assert: Callable


func run(assert_true: Callable) -> void:
	_assert = assert_true
	_test_no_choice_on_the_foes_turn()
	_test_random_is_written_on_the_card()
	_test_pick_decides_the_target()
	_test_without_pick_goes_to_the_biggest()
	_test_stale_pick_falls_back()
	_test_pending_skips_lone_candidate()
	_test_each_piece_has_its_own_pick()
	_test_action_carries_picks()
	_test_random_on_break_and_hurt()
	_test_forecast_hides_random_part()


func _new_match(hand_ids: Array = [], seed_value := 12345) -> MatchState:
	var deck: Array = []
	for i in MatchState.DECK_SIZE:
		deck.append(CardLibrary.find_by_id("sand"))
	var state := MatchState.new()
	state.start_match(deck, deck.duplicate(), A, seed_value)
	state.hand[A] = hand_ids.map(func(id: String) -> CardData: return CardLibrary.find_by_id(id))
	state.mana[A] = MatchState.MAX_MANA
	return state


func _place(
	state: MatchState, side: int, id: String, slot: int, health := 5, attack := 1
) -> CardInstance:
	var unit := CardInstance.new(CardLibrary.find_by_id(id))
	unit.health = health
	unit.attack = attack
	unit.summoned_this_turn = false
	state.board[side][slot] = unit
	return unit


func _picks(chosen: Dictionary) -> Array:
	var picks := TurnEndPicks.blank()
	for slot: int in chosen:
		picks[slot] = chosen[slot]
	return picks


## 相手のターンにも起こる効果は、選ばせられないので「1体に」とだけ書かない。
func _test_no_choice_on_the_foes_turn() -> void:
	for card: CardData in CardLibrary.all_cards():
		for effect in card.effects:
			if effect.trigger in CHOOSABLE:
				continue
			_assert.call(not effect.picks_target(), "%s は、選べない時の1体の決め方を持つ" % card.id)


func _test_random_is_written_on_the_card() -> void:
	for card: CardData in CardLibrary.all_cards():
		var random := card.effects.any(
			func(effect: CardEffectData) -> bool: return effect.random_target
		)
		if random:
			_assert.call(RANDOM_WORD in card.full_text, "%s の全文に「ランダム」とある" % card.id)


func _test_pick_decides_the_target() -> void:
	var state := _new_match()
	_place(state, A, "well", 0)
	var small := _place(state, A, "sand", 1, 2, 1)
	var big := _place(state, A, "sand", 4, 6, 3)
	state.end_turn(_picks({0: 1}))
	# 選んだ駒は +1 の後に砂が1粒落ちて体力が変わらない。
	_assert.call(small.health == 2 and big.health == 5, "ウェルは選んだ駒の体力を増やす")


func _test_without_pick_goes_to_the_biggest() -> void:
	var state := _new_match()
	_place(state, A, "salt", 0)
	var small := _place(state, A, "sand", 1, 2, 1)
	var big := _place(state, A, "sand", 4, 6, 3)
	state.end_turn()
	_assert.call(small.attack == 2 and big.attack == 5, "選ばなければ生涯ダメージの大きい駒になる")


func _test_stale_pick_falls_back() -> void:
	for wrong: int in [0, 3, MatchState.BOARD_SIZE, 99, -5]:
		var state := _new_match()
		_place(state, A, "well", 0)
		var only := _place(state, A, "sand", 1, 4, 1)
		state.end_turn(_picks({0: wrong}))
		_assert.call(only.health == 4, "選べない枠(%d)の指定は既定に任せる" % wrong)


func _test_pending_skips_lone_candidate() -> void:
	var state := _new_match()
	_place(state, A, "well", 2)
	_place(state, A, "sand", 1)
	_assert.call(TurnEndPicks.pending(state, A).is_empty(), "候補が1体なら聞かない")
	_place(state, A, "sand", 5)
	_assert.call(TurnEndPicks.pending(state, A) == [2], "候補が2体なら聞く")
	_assert.call(TurnEndPicks.candidates(state, A, 2) == [1, 5], "効果の駒自身は選べない")
	(state.board[A][2] as CardInstance).silenced = true
	_assert.call(TurnEndPicks.pending(state, A).is_empty(), "効果を消された駒は聞かない")
	_place(state, A, "delay", 2)
	_assert.call(TurnEndPicks.pending(state, A).is_empty(), "ランダムな効果は聞かない")


func _test_each_piece_has_its_own_pick() -> void:
	var state := _new_match()
	_place(state, A, "salt", 0)
	_place(state, A, "well", 5)
	var left := _place(state, A, "sand", 1, 4, 1)
	var right := _place(state, A, "sand", 3, 4, 1)
	_assert.call(TurnEndPicks.pending(state, A) == [0, 5], "左の駒から順に聞く")
	state.end_turn(_picks({0: 1, 5: 3}))
	_assert.call(left.attack == 3 and left.health == 3, "ソルトは左の駒の攻撃力を増やす")
	_assert.call(right.attack == 2 and right.health == 4, "ウェルは右の駒の体力を増やす")


## 選んだ結果は手に載り、JSONを通って数が小数になっても同じ結果になる。載っていない棋譜は既定に任せる。
func _test_action_carries_picks() -> void:
	_assert.call(not MatchAction.end_turn(A).has("picks"), "選ぶ駒がいなければ何も載せない")
	var action := MatchAction.end_turn(A, _picks({0: 1}))
	var sent: Dictionary = JSON.parse_string(JSON.stringify(action))
	for played: Dictionary in [action, sent]:
		var state := _new_match()
		_place(state, A, "well", 0)
		var small := _place(state, A, "sand", 1, 2, 1)
		_place(state, A, "sand", 4, 6, 3)
		played["side"] = int(played["side"])
		MatchAction.apply(state, played)
		_assert.call(small.health == 2, "棋譜に載せた対象で働く")


## 5枚とも、種を変えれば違う駒に当たる。
func _test_random_on_break_and_hurt() -> void:
	for id: String in ["fuse", "husk", "candle", "barb", "vault"]:
		var hurt: bool = id in ["barb", "vault"]
		var side := B if id in ["fuse", "barb"] else A
		var hit := {}
		for seed_value in range(1, SEEDS + 1):
			var state := _new_match([], seed_value)
			_place(state, A, id, 0)
			var pieces: Array = []
			for slot: int in [1, 3, 5]:
				pieces.append(_place(state, side, "sand", slot, 4, 3))
			if hurt:
				state.damage_unit(A, 0, 1)
			else:
				state.destroy_unit(A, 0)
			var changed := range(3).filter(func(i: int) -> bool: return pieces[i].health != 4)
			_assert.call(changed.size() == 1, "%s は1体だけに働く" % id)
			hit[changed] = true
		_assert.call(hit.size() == 3, "%s はどの駒にも当たりうる" % id)


## 砕けた駒のランダムな効果がだれに当たるかは、予測に出さない。1体しかいなければ決まっているので出す。
func _test_forecast_hides_random_part() -> void:
	var state := _new_match(["shatter"])
	_place(state, B, "fuse", 0, 1, 4)
	_place(state, A, "sand", 1)
	var target := {"side": B, "slot": 0}
	_assert.call(SpellForecast.compute(state, A, 0, target).size() == 2, "当たる駒が1体なら出す")
	_place(state, A, "sand", 3)
	var changes := SpellForecast.compute(state, A, 0, target)
	_assert.call(changes.size() == 1 and changes[0]["dead"], "決まっているぶんだけを出す")
	_assert.call(state.cast_spell(A, 0, target), "撃てる")
	var hurt := state.units(A).filter(func(unit: CardInstance) -> bool: return unit.health == 3)
	_assert.call(hurt.size() == 1, "本物ではランダムな1体に当たる")
