class_name WeeklyBossTests
extends RefCounted
## 週の区切りと今週の主(GameDesign.md 27章「今週の主」、Architecture.md 10.15節)の検証。

const UID := "weekly_test"
const FIRST_WEEK := "2026-12-07"
const SECONDS_PER_WEEK := 7 * 86400

var _assert: Callable


func run(assert_true: Callable) -> void:
	_assert = assert_true
	_test_week_changes_at_monday_midnight_jst()
	_test_every_pair_comes_before_repeating()
	_test_challenge_follows_the_week()
	_test_score_orders_by_the_contest()
	_test_best_is_kept_per_week()
	_test_first_win_of_the_week_pays()
	_test_merge_prefers_the_newer_and_the_better()
	_test_board_rank_and_entry()
	SoloProgress.reset_for_test()


func _utc(text: String) -> float:
	return Time.get_unix_time_from_datetime_string(text)


## 2026-12-06(日)15:00 UTC = 12-07(月)0:00 JST。
func _test_week_changes_at_monday_midnight_jst() -> void:
	var before := GameWeek.week_of(_utc("2026-12-06T14:59:59"))
	var after := GameWeek.week_of(_utc("2026-12-06T15:00:00"))
	_assert.call(before == "2026-11-30", "Sunday night still belongs to the old week: " + before)
	_assert.call(after == FIRST_WEEK, "Monday 0:00 JST starts the new week: " + after)
	_assert.call(
		GameWeek.week_of(_utc("2026-12-13T14:59:59")) == FIRST_WEEK, "the week lasts seven days"
	)
	_assert.call(
		GameWeek.number_of("2026-12-14") == GameWeek.number_of(FIRST_WEEK) + 1, "weeks are numbered"
	)


func _weeks(count: int) -> Array[String]:
	var weeks: Array[String] = []
	var start := _utc(FIRST_WEEK + "T00:00:00")
	for i in count:
		weeks.append(GameWeek.week_of(start + i * SECONDS_PER_WEEK))
	return weeks


func _test_every_pair_comes_before_repeating() -> void:
	var bosses := SoloGateLibrary.contested().size()
	var pairs := {}
	var last := ""
	var round_length := bosses * CardCpuDecks.deck_ids().size()
	for week in _weeks(round_length):
		var boss := WeeklyBoss.boss_of(week)
		_assert.call(boss.id != last, "the boss changes every week: " + week)
		last = boss.id
		pairs["%s/%s" % [boss.id, WeeklyBoss.cpu_deck_of(week)]] = true
	_assert.call(pairs.size() == round_length, "every boss meets every strategy once")


func _test_challenge_follows_the_week() -> void:
	var made := SoloChallenge.of_week(FIRST_WEEK, [])
	_assert.call(made.is_weekly() and made.gate == WeeklyBoss.boss_of(FIRST_WEEK), "this boss")
	_assert.call(made.cpu_deck == WeeklyBoss.cpu_deck_of(FIRST_WEEK), "with this strategy")
	_assert.call(
		made.difficulty() == CardCpuStrategy.Difficulty.EXPERT and not made.gentle,
		"everyone meets the same expert"
	)


func _boss(contest: SoloGateData.Contest) -> SoloGateData:
	for boss in SoloGateLibrary.contested():
		if boss.contest == contest:
			return boss
	return null


func _test_score_orders_by_the_contest() -> void:
	var fast := _boss(SoloGateData.Contest.FEW_TURNS)
	_assert.call(
		(
			WeeklyBoss.score_of(fast, 6, 1) > WeeklyBoss.score_of(fast, 7, 24)
			and WeeklyBoss.score_of(fast, 6, 2) > WeeklyBoss.score_of(fast, 6, 1)
		),
		"fewer turns first, then more hp"
	)
	var tough := _boss(SoloGateData.Contest.MUCH_HP)
	_assert.call(
		(
			WeeklyBoss.score_of(tough, 20, 9) > WeeklyBoss.score_of(tough, 5, 8)
			and WeeklyBoss.score_of(tough, 5, 9) > WeeklyBoss.score_of(tough, 6, 9)
		),
		"more hp first, then fewer turns"
	)


func _record(week: String, turns: int, hp: int) -> SoloRewards.Earned:
	return SoloProgress.record_win(UID, SoloChallenge.of_week(week, []), turns, hp)


func _test_best_is_kept_per_week() -> void:
	SoloProgress.reset_for_test()
	_assert.call(_record(FIRST_WEEK, 9, 9).is_best, "the first win is the best")
	_assert.call(not _record(FIRST_WEEK, 10, 8).is_best, "a worse win is not")
	_assert.call(int(SoloProgress.weekly_best(UID, FIRST_WEEK)["turns"]) == 9, "the best stays")
	_assert.call(_record(FIRST_WEEK, 8, 10).is_best, "a better win replaces it")
	_assert.call(SoloProgress.weekly_best(UID, "2026-12-14").is_empty(), "a new week starts empty")
	_assert.call(
		SoloProgress.beaten_count(UID) == 0, "the weekly boss does not light the gate screen"
	)


func _test_first_win_of_the_week_pays() -> void:
	SoloProgress.reset_for_test()
	var first := _record(FIRST_WEEK, 9, 9)
	_assert.call(first.gold == SoloRewards.WEEKLY_GOLD, "the first win of the week pays")
	_assert.call(
		first.milestones.size() == 1 and first.milestones[0]["card_set"] == "solo_goad",
		"the weekly boss is also a boss for the milestone"
	)
	_assert.call(_record(FIRST_WEEK, 8, 9).gold == 0, "later wins pay nothing more")
	var next := _record("2026-12-14", 9, 9)
	_assert.call(next.gold == SoloRewards.WEEKLY_GOLD, "the next week pays again")
	_assert.call(next.milestones.is_empty(), "the milestone is paid once")


func _test_merge_prefers_the_newer_and_the_better() -> void:
	SoloProgress.reset_for_test()
	_record(FIRST_WEEK, 9, 9)
	var newer := {"week": "2026-12-14", "turns": 20, "hp": 1}
	SoloProgress.merge_remote(UID, {"weekly_boss": newer})
	_assert.call(
		int(SoloProgress.weekly_best(UID, "2026-12-14").get("turns", 0)) == 20,
		"the newer week wins"
	)
	var worse := {"week": "2026-12-14", "turns": 30, "hp": 1}
	_assert.call(
		SoloProgress.merge_remote(
			UID, {"weekly_boss": worse, "tried": true, "milestones": ["solo_cleared"]}
		),
		"a better record on this device must be sent again"
	)
	_assert.call(
		int(SoloProgress.weekly_best(UID, "2026-12-14")["turns"]) == 20, "and it is not lowered"
	)


func _test_board_rank_and_entry() -> void:
	WeeklyBossBoard.clear_cache()
	_assert.call(
		WeeklyBossBoard.entry_path(FIRST_WEEK, "u1") == "weekly_boss/2026-12-07/entries/u1",
		"the record is kept under the week"
	)
	var entry := WeeklyBossBoard.entry_of(FIRST_WEEK, 7, 12)
	_assert.call(
		entry["score"] == WeeklyBoss.score_of(WeeklyBoss.boss_of(FIRST_WEEK), 7, 12),
		"the sent score follows the boss of that week"
	)
	WeeklyBossBoard.set_cache_for_test(FIRST_WEEK, [{"uid": "a"}, {"uid": "b"}])
	_assert.call(
		(
			WeeklyBossBoard.cached_rank(FIRST_WEEK, "b") == 2
			and WeeklyBossBoard.cached_rank(FIRST_WEEK, "z") == 0
			and WeeklyBossBoard.cached_rank("2026-12-14", "b") == 0
		),
		"rank lookup by uid"
	)
	WeeklyBossBoard.clear_cache()
