extends RefCounted
## 手(`MatchAction`)で対局を進める検証。CPU同士が最後まで指し切れること、同じ種と同じ手で同じ対局になること。

var _assert: Callable


func run(assert_true: Callable) -> void:
	_assert = assert_true
	_test_match_action_round_trip()
	_test_cpu_finishes_a_full_match()
	_test_same_seed_reproduces_the_same_match()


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


func _test_match_action_round_trip() -> void:
	var state := _new_match()
	state.hand[MatchState.Side.A] = [_card("sand")]
	state.mana[MatchState.Side.A] = 5
	var played := MatchAction.apply(state, MatchAction.play(MatchState.Side.A, 0, 0))
	_assert.call(played, "MatchAction should route a play action to the board")
	MatchAction.apply(state, MatchAction.end_turn(MatchState.Side.A))
	_assert.call(state.current_turn == MatchState.Side.B, "end_turn should pass the turn")
	MatchAction.apply(state, {"type": "surrender", "side": MatchState.Side.B})
	_assert.call(
		state.winner == MatchState.Side.A, "surrender should hand the win to the other side"
	)


## CPU同士が最後まで指し切れること。無限ループ・不正手で止まらないことの回帰テスト。
func _test_cpu_finishes_a_full_match() -> void:
	var state := _new_match("sand", "sword")
	var cpu := CardCpuStrategy.new()
	var turns := 0
	while not state.is_match_over() and turns < MatchState.MAX_TURNS + 5:
		cpu.take_turn(state, state.current_turn)
		turns += 1
	_assert.call(state.is_match_over(), "a cpu vs cpu match should reach an end")
	_assert.call(
		state.hp[MatchState.Side.A] <= 0 or state.hp[MatchState.Side.B] <= 0 or state.winner < 0,
		"the match should end because a player ran out of hp (or hit the turn cap)"
	)


## 同じデッキと同じ種から始め、同じ手を流せば同じ盤面になること。
## オンライン対戦は両者がこの再現性の上で同じ対局を進め、リプレイも同じ経路で再生する。
func _test_same_seed_reproduces_the_same_match() -> void:
	var deck_a := _deck_of("sand")
	var deck_b := _deck_of("sword")
	var seed_value := 20260827

	var live := MatchState.new()
	live.start_match(deck_a, deck_b, MatchState.Side.A, seed_value)
	var recorded: Array = []
	var cpu := CardCpuStrategy.new()
	var guard := 0
	while not live.is_match_over() and guard < 400:
		guard += 1
		var action := cpu.choose_action(live, live.current_turn)
		recorded.append(action)
		MatchAction.apply(live, action)
	_assert.call(live.is_match_over(), "the recorded match should have reached an end")

	var replay := MatchState.new()
	replay.start_match(deck_a, deck_b, MatchState.Side.A, seed_value)
	for action in recorded:
		MatchAction.apply(replay, action)
	_assert.call(
		(
			replay.hp[MatchState.Side.A] == live.hp[MatchState.Side.A]
			and replay.hp[MatchState.Side.B] == live.hp[MatchState.Side.B]
		),
		"replaying the same actions should reach the same hp"
	)
	_assert.call(replay.winner == live.winner, "replaying should reach the same winner")
	_assert.call(
		replay.turn_count == live.turn_count, "replaying should take the same number of turns"
	)
	for side in [MatchState.Side.A, MatchState.Side.B]:
		for slot in MatchState.BOARD_SIZE:
			var a: CardInstance = live.board[side][slot]
			var b: CardInstance = replay.board[side][slot]
			var same := (
				(a == null and b == null)
				or (a != null and b != null and a.data == b.data and a.health == b.health)
			)
			_assert.call(same, "replaying should reach the same board at %d/%d" % [side, slot])
