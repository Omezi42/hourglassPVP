class_name SoloModeTests
extends RefCounted
## 関門と主(GameDesign.md 27章、Architecture.md 10.15節)の検証。データの不変条件・特殊ルール・
## 進み具合と報酬を確かめる。今週の主は `weekly_boss_tests.gd`。

const SIDE_A := MatchState.Side.A
const SIDE_B := MatchState.Side.B
const UID := "solo_test"
const SEED := 12345

var _assert: Callable


func run(assert_true: Callable) -> void:
	_assert = assert_true
	_test_defaults_match_existing_behavior()
	_test_sand_drop_count_drops_extra_grains()
	_test_flip_disabled_blocks_only_the_normal_flip()
	_test_clash_damage_multiplier_doubles_combat_damage()
	_test_gates_are_complete()
	_test_belonging_words()
	_test_bosses_are_complete()
	_test_foe_hp_follows_the_gate_and_the_gentle_cut()
	_test_flip_rights_follow_the_gate()
	_test_opening_boards_are_placed()
	_test_survive_gate_is_won_by_lasting()
	_test_race_gate_is_lost_at_the_deadline()
	_test_wipe_gate_is_won_by_clearing_the_board()
	_test_mirror_uses_the_players_deck()
	_test_quick_deck_changes_copies_only()
	_test_crossing_keeps_the_best_level()
	_test_bosses_open_by_crossed_gates()
	_test_first_rewards_are_paid_once()
	_test_milestones_arrive_once()
	_test_next_card_is_announced_until_it_arrives()
	_test_guides_match_the_milestones()
	_test_tried_and_last_gate_are_remembered()
	_test_merge_keeps_the_better_side()
	SoloProgress.reset_for_test()


func _deck_of(id: String) -> Array:
	var cards: Array = []
	for i in MatchState.DECK_SIZE:
		cards.append(CardLibrary.find_by_id(id))
	return cards


func _new_match() -> MatchState:
	var state := MatchState.new()
	state.start_match(_deck_of("sand"), _deck_of("sand"), SIDE_A, SEED)
	return state


## 砂を落とした駒を直接置く(体力0で反転して壊れないように)。
func _place(state: MatchState, side: int, slot: int, dropped: int) -> CardInstance:
	var unit := CardInstance.new(CardLibrary.find_by_id("sand"))
	unit.summoned_this_turn = false
	unit.drop_sand(dropped)
	state.board[side][slot] = unit
	return unit


func _challenge(id: String, level := SoloChallenge.Level.EXPERT) -> SoloChallenge:
	return SoloChallenge.at_gate(SoloGateLibrary.find_by_id(id), level, _deck_of("sand"))


## 所属と強さは分けて渡す。主には強さが無い(27章)。
func _test_belonging_words() -> void:
	var gate := SoloChallenge.at_gate(
		SoloGateLibrary.all_gates()[0], SoloChallenge.Level.EXPERT, []
	)
	_assert.call(gate.belongs_to() == "関門" and gate.level_name() == "上級", "a gate and its level")
	var boss := SoloChallenge.at_gate(
		SoloGateLibrary.all_bosses()[0], SoloChallenge.Level.EXPERT, []
	)
	_assert.call(boss.belongs_to() == "主" and boss.level_name().is_empty(), "a boss has no level")


## 関門のルールを重ねた対局。`rules` は信号の相手なので、対局より先に消えないよう一緒に返す。
func _match_at(challenge: SoloChallenge) -> Array:
	var state := _new_match()
	var rules := SoloBattleRules.new()
	rules.apply(state, SIDE_A, challenge)
	return [state, rules]


func _test_defaults_match_existing_behavior() -> void:
	var state := _new_match()
	_assert.call(state.sand_drop_count == 1, "sand_drop_count should default to 1")
	_assert.call(not state.flip_disabled, "flip_disabled should default to false")
	_assert.call(state.clash_damage_multiplier == 1, "clash_damage_multiplier defaults to 1")


func _test_sand_drop_count_drops_extra_grains() -> void:
	var state := _new_match()
	var unit := _place(state, SIDE_A, 0, 0)
	var health := unit.health
	state.sand_drop_count = 2
	state.end_turn()
	_assert.call(
		unit.health == health - 2 and unit.attack == 2,
		"sand_drop_count should move that many grains at turn end"
	)


func _test_flip_disabled_blocks_only_the_normal_flip() -> void:
	var state := _new_match()
	var unit := _place(state, SIDE_A, 0, 2)
	var before := Vector2i(unit.health, unit.attack)
	state.flip_disabled = true
	_assert.call(not state.can_flip(SIDE_A, 0), "flip_disabled should block the normal flip")
	_assert.call(not state.flip(SIDE_A, 0), "flip() should fail while flip_disabled is set")
	state.flip_right_remaining[SIDE_A] = 1
	_assert.call(state.use_flip_right(SIDE_A, SIDE_A, 0), "the flip right still works (27章)")
	_assert.call(
		Vector2i(unit.attack, unit.health) == before, "the flip right should swap health and attack"
	)


func _test_clash_damage_multiplier_doubles_combat_damage() -> void:
	var state := _new_match()
	var attacker := _place(state, SIDE_A, 0, 1)
	var defender := _place(state, SIDE_B, 0, 1)
	var health := attacker.health
	state.clash_damage_multiplier = 2
	state.attack(SIDE_A, 0, 0)
	_assert.call(
		attacker.health == health - 2 and defender.health == health - 2,
		"clash_damage_multiplier should double the damage on both sides"
	)


func _test_gates_are_complete() -> void:
	var gates := SoloGateLibrary.all_gates()
	_assert.call(gates.size() == 11, "GameDesign.md 27章 lists eleven gates")
	var seen := {}
	for i in gates.size():
		var gate := gates[i]
		_check_entry(gate, seen)
		_assert.call(gate.order == i + 1, "gates are numbered without gaps: " + gate.id)
		_assert.call(not gate.is_boss(), "a gate has no opening condition: " + gate.id)
		_assert.call(
			gate.contest == SoloGateData.Contest.NONE, "a gate is not contested: " + gate.id
		)
		var timed := (
			gate.win_condition
			in [SoloGateData.WinCondition.SURVIVE_TURNS, SoloGateData.WinCondition.WIN_WITHIN_TURNS]
		)
		_assert.call(
			(gate.survive_turns > 0) == timed, "only a turn-count gate has a target: " + gate.id
		)


func _test_bosses_are_complete() -> void:
	var bosses := SoloGateLibrary.all_bosses()
	var opens: Array[int] = []
	var seen := {}
	for boss in bosses:
		_check_entry(boss, seen)
		opens.append(boss.opens_at)
		_assert.call(boss.is_boss(), "a boss needs an opening condition: " + boss.id)
		_assert.call(
			not SoloGateLibrary.all_gates().has(boss), "a boss is not in the gates: " + boss.id
		)
	_assert.call(opens == [3, 6, 8, 10], "bosses appear at 3, 6, 8 and 10 gates (27章)")
	var contested := SoloGateLibrary.contested().map(
		func(one: SoloGateData) -> String: return one.id
	)
	_assert.call(
		contested == ["hasty", "fortress", "quicksand"],
		"the mirror lord never becomes the weekly boss (27章)"
	)


func _check_entry(gate: SoloGateData, seen: Dictionary) -> void:
	_assert.call(not seen.has(gate.id), "ids must be unique: " + gate.id)
	seen[gate.id] = true
	_assert.call(SoloGateLibrary.find_by_id(gate.id) == gate, "find_by_id sees it: " + gate.id)
	_assert.call(not gate.display_name.is_empty(), "a name is needed: " + gate.id)
	_assert.call(not gate.description.is_empty(), "a rule is needed: " + gate.id)
	_assert.call(HourglassForms.has_vessel(gate.vessel), "the vessel must exist: " + gate.id)
	_assert.call(
		gate.foe_uses_player_deck == gate.cpu_deck.is_empty(),
		"the foe brings either its own deck or a copy of yours: " + gate.id
	)
	if not gate.cpu_deck.is_empty():
		_assert.call(
			CardCpuDecks.deck_ids().has(gate.cpu_deck), "the strategy must exist: " + gate.id
		)
	for row in gate.own_board_units + gate.foe_board_units:
		_assert.call(
			not PuzzleStageData.parse_unit(row).is_empty(), "unit row: %s (%s)" % [row, gate.id]
		)


func _test_foe_hp_follows_the_gate_and_the_gentle_cut() -> void:
	for gate in SoloGateLibrary.all_gates() + SoloGateLibrary.all_bosses():
		for gentle: bool in [false, true]:
			var challenge := _challenge(gate.id)
			challenge.gentle = gentle
			var state: MatchState = _match_at(challenge)[0]
			var expected := MatchState.INITIAL_HP + gate.foe_hp_bonus
			if gentle:
				# もともと少ない関門では、合わせて10まで(27章)。
				var already := clampi(-gate.foe_hp_bonus, 0, SoloChallenge.GENTLE_HP_CUT)
				expected -= SoloChallenge.GENTLE_HP_CUT - already
			_assert.call(state.hp[SIDE_B] == expected, "foe hp at %s: %d" % [gate.id, expected])
			_assert.call(
				state.hp[SIDE_A] == MatchState.INITIAL_HP, "your hp never changes: " + gate.id
			)


func _test_flip_rights_follow_the_gate() -> void:
	var state: MatchState = _match_at(_challenge("flip_duel"))[0]
	_assert.call(
		state.flip_right_remaining[SIDE_A] == 3 and state.flip_right_remaining[SIDE_B] == 3,
		"both sides have three flip rights (27章)"
	)


func _test_opening_boards_are_placed() -> void:
	for gate in SoloGateLibrary.all_gates() + SoloGateLibrary.all_bosses():
		var state: MatchState = _match_at(_challenge(gate.id))[0]
		_assert.call(
			(
				state.units(SIDE_A).size() == gate.own_board_units.size()
				and state.units(SIDE_B).size() == gate.foe_board_units.size()
			),
			"the opening board should be on the table: " + gate.id
		)


func _test_survive_gate_is_won_by_lasting() -> void:
	var made := _match_at(_challenge("survive"))
	var state: MatchState = made[0]
	var rules: SoloBattleRules = made[1]
	var gate := SoloGateLibrary.find_by_id("survive")
	state.board[SIDE_B].fill(null)
	_end_turns(state, gate.survive_turns - 1)
	_assert.call(not state.is_match_over(), "it is not over before the last turn")
	_end_turns(state, 2)
	_assert.call(state.is_match_over() and state.winner == SIDE_A, "lasting to the end wins")
	_assert.call(rules.decided, "the rule decided the match, not a surrender by the player")


func _test_race_gate_is_lost_at_the_deadline() -> void:
	var made := _match_at(_challenge("race"))
	var state: MatchState = made[0]
	var gate := SoloGateLibrary.find_by_id("race")
	_assert.call(
		SoloBattleRules.remaining_for(state, SIDE_A, gate) == 10, "ten turns of your own (27章)"
	)
	_end_turns(state, gate.survive_turns)
	_assert.call(state.is_match_over() and state.winner == SIDE_B, "the deadline loses the match")


func _end_turns(state: MatchState, count: int) -> void:
	for i in count:
		if not state.is_match_over():
			state.end_turn()


func _test_wipe_gate_is_won_by_clearing_the_board() -> void:
	var made := _match_at(_challenge("empty_board"))
	var state: MatchState = made[0]
	for slot in MatchState.BOARD_SIZE:
		var unit: CardInstance = state.board[SIDE_B][slot]
		if unit == null:
			continue
		_assert.call(not state.is_match_over(), "it goes on while a unit is left")
		state.board[SIDE_B][slot] = null
		state.unit_destroyed.emit(SIDE_B, slot, unit.data)
	_assert.call(state.is_match_over() and state.winner == SIDE_A, "an empty board wins")


func _test_mirror_uses_the_players_deck() -> void:
	for id: String in ["mirror", "mirror_lord"]:
		var challenge := _challenge(id)
		_assert.call(
			SoloBattleRules.foe_deck(challenge) == challenge.deck, "a copy of your deck: " + id
		)
	var other := SoloBattleRules.foe_deck(_challenge("guard_wall"))
	_assert.call(other == CardCpuDecks.deck_of("rush"), "the guard wall brings the rush deck")


func _test_quick_deck_changes_copies_only() -> void:
	var sand := CardLibrary.find_by_id("sand")
	var attack := sand.initial_attack
	for card: CardData in SoloBattleRules.quick_deck([sand]):
		_assert.call(card.keywords.has(CardEnums.Keyword.QUICK), "every unit gains quick")
		_assert.call(
			card.initial_attack == attack + SoloBattleRules.HASTY_DROP, "two grains have fallen"
		)
	_assert.call(
		not sand.keywords.has(CardEnums.Keyword.QUICK) and sand.initial_attack == attack,
		"the shared card must stay as it is"
	)
	for card: CardData in CardCpuDecks.deck_of("basic"):
		if card.is_spell:
			_assert.call(SoloBattleRules.quick_deck([card])[0] == card, "spells are left alone")


func _win(id: String, level := SoloChallenge.Level.EXPERT) -> SoloRewards.Earned:
	return SoloProgress.record_win(UID, _challenge(id, level), 7, 12)


func _test_crossing_keeps_the_best_level() -> void:
	SoloProgress.reset_for_test()
	_assert.call(SoloProgress.crossed_count(UID) == 0, "nothing is crossed at first")
	_win("guard_wall", SoloChallenge.Level.NORMAL)
	_win("guard_wall", SoloChallenge.Level.BEGINNER)
	_assert.call(
		SoloProgress.level_of(UID, "guard_wall") == SoloChallenge.Level.NORMAL,
		"an easier win must not lower the record"
	)
	_assert.call(SoloProgress.crossed_count(UID) == 1, "one gate is one, whatever the level")


func _test_bosses_open_by_crossed_gates() -> void:
	SoloProgress.reset_for_test()
	var bosses := SoloGateLibrary.all_bosses()
	_assert.call(SoloProgress.next_boss(UID) == bosses[0], "the first boss is next")
	var gates := SoloGateLibrary.all_gates()
	for i in gates.size():
		_win(gates[i].id, SoloChallenge.Level.BEGINNER)
		for boss in bosses:
			_assert.call(
				SoloProgress.is_open(UID, boss) == (i + 1 >= boss.opens_at),
				"%s after %d gates" % [boss.id, i + 1]
			)
	_assert.call(SoloProgress.next_boss(UID) == null, "no boss is left to appear")
	_win("hasty")
	_assert.call(SoloProgress.beaten_count(UID) == 1, "a beaten boss is counted")
	_assert.call(SoloProgress.crossed_count(UID) == gates.size(), "a boss is not a gate")


func _test_first_rewards_are_paid_once() -> void:
	SoloProgress.reset_for_test()
	_assert.call(_win("race", SoloChallenge.Level.BEGINNER).gold == 30, "beginner pays 30")
	_assert.call(_win("race", SoloChallenge.Level.BEGINNER).gold == 0, "the same win pays nothing")
	_assert.call(_win("race", SoloChallenge.Level.EXPERT).gold == 100, "normal and expert together")
	_assert.call(_win("race", SoloChallenge.Level.NORMAL).gold == 0, "a skipped level is paid")
	_assert.call(_win("swarm", SoloChallenge.Level.EXPERT).gold == 130, "straight to expert")
	_assert.call(_win("hasty").gold == 100 and _win("hasty").gold == 0, "a boss pays 100 once")


func _test_milestones_arrive_once() -> void:
	SoloProgress.reset_for_test()
	var got: Array[String] = []
	for gate in SoloGateLibrary.all_gates().slice(0, 5):
		for one in _win(gate.id, SoloChallenge.Level.BEGINNER).milestones:
			got.append("%d:%s" % [SoloProgress.crossed_count(UID), one["card_set"]])
	_assert.call(
		got == ["2:solo_chime", "4:solo_ward"], "cards arrive at 2 and 4 gates: %s" % [got]
	)
	var boss := _win("hasty").milestones
	_assert.call(
		boss.size() == 1 and boss[0]["card_set"] == "solo_goad" and boss[0]["icon"] == "glow",
		"the first boss brings the card and the icon"
	)
	_assert.call(_win("fortress").milestones.is_empty(), "a second boss brings nothing more")


func _test_next_card_is_announced_until_it_arrives() -> void:
	SoloProgress.reset_for_test()
	var rows: Array[String] = []
	for gate in SoloGateLibrary.all_gates().slice(0, 5):
		rows.append(GateScreen.progress_lines(UID)[1])
		_win(gate.id, SoloChallenge.Level.BEGINNER)
	var expected: Array[String] = [
		"あと2つ越えると チャイムが手に入る",
		"あと1つ越えると チャイムが手に入る",
		"あと1つ越えると 急ぎの主が現れる",
		"あと1つ越えると ウォードが手に入る",
		"あと2つ越えると 城塞の主が現れる",
	]
	_assert.call(rows == expected, "the nearest thing is announced: %s" % [rows])
	SoloProgress.reset_for_test()
	SoloProgress.merge_remote(UID, {"gates": {"flip_duel": 1, "guard_wall": 1, "outpaced": 1}})
	var merged := GateScreen.progress_lines(UID)[1]
	_assert.call(merged == "あと1つ越えると チャイムが手に入る", "a merged record: " + merged)
	var before := GateScreen._boss_prize(UID, SoloRewards.BOSS_GOLD)
	_assert.call(before == "倒すと 砂金 100 と 揺さぶりの一手", "the card is listed: " + before)
	_win("hasty")
	var after := GateScreen._boss_prize(UID, SoloRewards.BOSS_GOLD)
	_assert.call(after == "倒すと 砂金 100", "a received card is not listed again: " + after)


## 持っていないカードを押したときの案内文が、渡す条件と食い違わないこと。
func _test_guides_match_the_milestones() -> void:
	for one in SoloRewards.MILESTONES:
		var need := "関門を%dつ越える" % one["gates"] if one.has("gates") else ""
		if need.is_empty():
			need = "主を%d体倒す" % one["bosses"]
		var guide := CardSetLibrary.description(one["card_set"])
		_assert.call(guide.contains(need), "the guide of %s: %s" % [one["card_set"], guide])


func _test_tried_and_last_gate_are_remembered() -> void:
	SoloProgress.reset_for_test()
	_assert.call(not SoloProgress.has_tried(UID), "nothing has been tried yet")
	SoloProgress.mark_tried(UID)
	SoloProgress.remember_gate(UID, "race")
	_assert.call(SoloProgress.has_tried(UID), "a lost match still counts as tried")
	_assert.call(SoloProgress.last_gate(UID) == "race", "the chosen gate is kept")
	_assert.call(not SoloProgress.has_tried("someone_else"), "records are kept per account")


func _test_merge_keeps_the_better_side() -> void:
	SoloProgress.reset_for_test()
	_win("race", SoloChallenge.Level.EXPERT)
	var remote := {
		"gates": {"race": 1, "swarm": 2}, "milestones": ["solo_wins_2"], "run": {"floor": 3}
	}
	_assert.call(SoloProgress.merge_remote(UID, remote), "this device is ahead on one gate")
	_assert.call(
		SoloProgress.level_of(UID, "race") == 3 and SoloProgress.level_of(UID, "swarm") == 2,
		"each gate keeps the higher level"
	)
	var sent := SoloProgress.sync_snapshot(UID)
	_assert.call(sent["run"] == {"floor": 3}, "fields of an older version are left as they are")
	_assert.call(not SoloProgress.merge_remote(UID, sent), "the same record needs no sending")
	_assert.call(
		_win("no_flip").milestones.is_empty(), "a milestone received elsewhere is not paid again"
	)
