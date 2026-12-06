class_name PvpDisplayTests
extends RefCounted
## 対人まわりの表示の検証(GameDesign.md 9章・11章・28章)。
## ルームマッチ入口のランクマッチ待機人数の1行、対局開始の幕の相手の段位と主な弾、今週のランク勝利数の順位表。

const WEEK := "2026-12-07"
const SET_ID := "still_time"

var _assert: Callable


func run(assert_true: Callable) -> void:
	_assert = assert_true
	_test_room_entrance_line()
	_test_foe_tier_follows_the_season()
	_test_dominant_set()
	_test_foe_note()
	_test_weekly_rank_board_cache_and_rank()
	_test_weekly_row_hides_hp_when_negative()


func _deck_of(set_id: String, count: int) -> Array:
	var deck: Array = []
	var ids := CardSetLibrary.card_ids(set_id)
	for i in count:
		deck.append(CardLibrary.find_by_id(ids[i % ids.size()]))
	return deck


func _test_room_entrance_line() -> void:
	_assert.call(RankedWaitLine.room_entrance_line(-1).is_empty(), "room line is empty when unread")
	_assert.call(RankedWaitLine.room_entrance_line(0).is_empty(), "room line is empty with nobody")
	_assert.call(
		RankedWaitLine.room_entrance_line(3) == "いま 3人がランクマッチで相手を待っています",
		"room line names the number waiting for ranked"
	)


func _test_foe_tier_follows_the_season() -> void:
	var now := RankProgress.current_season_key()
	_assert.call(
		FoeStanding.tier_of({"rank_tier": "gold2", "rank_season": now}) == "gold2",
		"this season's tier is shown as it is"
	)
	_assert.call(
		(
			FoeStanding.tier_of({"rank_tier": "gold2", "rank_season": "2000-01"})
			== RankRules.INITIAL_TIER
		),
		"a tier from a past season is the reset tier"
	)
	_assert.call(
		FoeStanding.tier_of({}) == RankRules.INITIAL_TIER, "no rank fields is the first tier"
	)


func _test_dominant_set() -> void:
	var base_only: Array = []
	for card in CardLibrary.all_cards():
		if (card as CardData).set_id.is_empty():
			base_only.append(card)
		if base_only.size() >= FoeStanding.MIN_THEME_CARDS + 2:
			break
	_assert.call(FoeStanding.dominant_set(base_only).is_empty(), "base set cards are not a theme")
	_assert.call(
		FoeStanding.dominant_set(_deck_of(SET_ID, FoeStanding.MIN_THEME_CARDS - 1)).is_empty(),
		"too few cards of a theme is no theme"
	)
	var deck := _deck_of(SET_ID, FoeStanding.MIN_THEME_CARDS + 2) + base_only
	_assert.call(FoeStanding.dominant_set(deck) == SET_ID, "the most frequent theme wins")


func _test_foe_note() -> void:
	var note := FoeStanding.note(
		{"rank_tier": "silver3", "rank_season": RankProgress.current_season_key()},
		_deck_of(SET_ID, FoeStanding.MIN_THEME_CARDS)
	)
	_assert.call(note["tier"] == RankRules.display_name("silver3"), "note carries the tier name")
	_assert.call(
		note["theme"] == CardSetLibrary.display_name(SET_ID), "note carries the theme name"
	)
	var empty := FoeStanding.note({}, [])
	_assert.call(
		str(empty["theme"]).is_empty() and empty["emblem"] == null,
		"no theme leaves the emblem and theme name empty"
	)


func _test_weekly_rank_board_cache_and_rank() -> void:
	WeeklyRankBoard.clear_cache()
	_assert.call(
		WeeklyRankBoard.entry_path(WEEK, "u1") == "weekly_ranked/%s/entries/u1" % WEEK,
		"entry path is under the week"
	)
	var rows := [
		{"uid": "a", "name": "A", "icon": "x", "wins": 5},
		{"uid": "b", "name": "B", "icon": "x", "wins": 3},
	]
	WeeklyRankBoard.set_cache_for_test(WEEK, rows, 3)
	_assert.call(
		WeeklyBoard.rank_in(rows, "b") == 2 and WeeklyBoard.rank_in(rows, "z") == 0,
		"rank lookup is shared with the expedition board"
	)
	WeeklyRankBoard.clear_cache()


func _test_weekly_row_hides_hp_when_negative() -> void:
	var row := RankBoardRow.new()
	row.weekly = true
	row.hp_left = -1
	var without := row._weekly_standing_width()
	row.hp_left = 5
	_assert.call(
		without < row._weekly_standing_width(), "the wins-only row is narrower than the HP row"
	)
	row.free()
