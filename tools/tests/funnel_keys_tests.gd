extends RefCounted
## 通過数のうち、種別をキー名へ埋める項目(GameDesign.md 22章 / Architecture.md 10.9節)の組み立てと、
## 「最初の1回だけ」「1つだけ」の数え方を検証する。時間切れの記録の中身もここで確かめる。

const TEST_SAVE := "user://funnel_keys_test.json"

var _assert: Callable


func run(assert_true: Callable) -> void:
	_assert = assert_true
	DirAccess.remove_absolute(TEST_SAVE)
	FunnelService.use_for_test(TEST_SAVE)
	_check_key_names()
	_check_main_set()
	_check_solo_departure()
	_check_first_cpu_end()
	_check_ranked_exclusive()
	_check_timeout_record()
	DirAccess.remove_absolute(TEST_SAVE)


func _check_key_names() -> void:
	_assert.call(FunnelService.solo_start_depth(2) == "solo_start_depth2", "depth key")
	_assert.call(FunnelService.launch_at(7) == "launch_at_07", "launch hour is zero padded")
	_assert.call(FunnelService.launch_at(19) == "launch_at_19", "launch hour key")
	_assert.call(FunnelService.cpu_end_level(1) == "match_end_cpu_lv1", "cpu level key")
	_assert.call(FunnelService.cpu_end_set("echo") == "match_end_cpu_set_echo", "cpu set key")
	_assert.call(
		FunnelService.ranked_matched_band(3.0) == "ranked_matched_in_5", "under the first limit"
	)
	_assert.call(
		FunnelService.ranked_matched_band(5.0) == "ranked_matched_in_15",
		"a limit belongs to the next band"
	)
	_assert.call(
		FunnelService.ranked_matched_band(45.0) == "ranked_matched_in_60", "under the last limit"
	)
	_assert.call(
		FunnelService.ranked_matched_band(90.0) == FunnelService.RANKED_MATCHED_OVER,
		"past the last limit"
	)


func _check_main_set() -> void:
	var deck: Array = [_card("b"), _card("a"), _card("a"), _card("b"), _card("")]
	_assert.call(FunnelService.main_set_of(deck) == "a", "a tie should go to the smaller id")
	deck.append(_card("b"))
	_assert.call(FunnelService.main_set_of(deck) == "b", "the most frequent set should win")
	_assert.call(FunnelService.main_set_of([_card("")]).is_empty(), "no set should give empty")


func _check_solo_departure() -> void:
	FunnelService.reach_solo_departure("rush", 0)
	_assert.call(FunnelService.has_reached(FunnelService.SOLO_START), "first departure is a start")
	_assert.call(FunnelService.has_reached(FunnelService.solo_start_depth(0)), "depth is counted")
	FunnelService.reach_solo_departure("rush", 1)
	_assert.call(
		(
			FunnelService.has_reached(FunnelService.SOLO_AGAIN)
			and FunnelService.has_reached(FunnelService.SOLO_AGAIN_SAME)
			and not FunnelService.has_reached(FunnelService.SOLO_AGAIN_CHANGED)
		),
		"the same strategy again should be counted as the same"
	)
	FunnelService.reach_solo_departure("heavy", 1)
	_assert.call(
		not FunnelService.has_reached(FunnelService.SOLO_AGAIN_CHANGED),
		"only the first repeat should be compared"
	)


func _check_first_cpu_end() -> void:
	FunnelService.reach_first_cpu_end(1, [_card("echo"), _card("echo")])
	_assert.call(
		(
			FunnelService.has_reached(FunnelService.cpu_end_level(1))
			and FunnelService.has_reached(FunnelService.cpu_end_set("echo"))
		),
		"the first CPU match should count its level and main set"
	)
	FunnelService.reach_first_cpu_end(2, [_card("other")])
	_assert.call(
		(
			not FunnelService.has_reached(FunnelService.cpu_end_level(2))
			and not FunnelService.has_reached(FunnelService.cpu_end_set("other"))
		),
		"a later CPU match should not be counted"
	)


func _check_ranked_exclusive() -> void:
	DirAccess.remove_absolute(TEST_SAVE)
	FunnelService.use_for_test(TEST_SAVE)
	var tree := Engine.get_main_loop() as SceneTree
	var tracker := RankedWaitFunnel.new(tree.root)
	tracker.begin()
	tracker.switched_to_cpu()
	tracker.end(FunnelService.RANKED_MATCHED)
	_assert.call(
		(
			FunnelService.has_reached(FunnelService.RANKED_MATCHED)
			and FunnelService.has_reached(FunnelService.ranked_matched_band(0.0))
			and not FunnelService.has_reached(FunnelService.RANKED_CPU)
		),
		"matching after the cpu button should count only the match"
	)


func _check_timeout_record() -> void:
	var state := MatchState.new()
	state.winner = MatchState.Side.A
	state.end_reason = MatchState.EndReason.TIMEOUT
	state.turn_count = 7
	state.hand = {MatchState.Side.A: [1], MatchState.Side.B: [1, 2, 3]}
	var record := MatchRecordService._build({}, CurrencyRules.MatchKind.ROOM, state)
	_assert.call(int(record.get("timeout_turn", -1)) == 7, "the timed-out turn should be recorded")
	_assert.call(
		int(record.get("timeout_hand", -1)) == 3, "the loser's hand size should be recorded"
	)
	state.end_reason = MatchState.EndReason.HP_DEPLETED
	_assert.call(
		not MatchRecordService._build({}, CurrencyRules.MatchKind.ROOM, state).has("timeout_turn"),
		"other endings should not carry timeout fields"
	)
	state.free()


func _card(set_id: String) -> CardData:
	var card := CardData.new()
	card.set_id = set_id
	return card
