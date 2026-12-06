extends RefCounted
## 収集の表示(GameDesign.md 9章・24章・27章)の検証。
## デッキ編集の絞り込みのテーマ / 図鑑のテーマ順の見出し / 今日の1問の連続日数 / 遠征の束の弾のテーマ。

var _assert: Callable


func run(assert_true: Callable) -> void:
	_assert = assert_true
	_test_theme_filter_matches_by_set_id()
	_test_theme_groups_follow_packs()
	_test_almanac_groups_put_base_first_and_count_owned()
	_test_streak_counts_consecutive_days()
	_test_streak_note_hides_short_runs()
	_test_bundle_offer_ends_with_a_set_theme()


func _test_theme_filter_matches_by_set_id() -> void:
	var base := CardLibrary.find_by_id("sand")
	var themed := CardLibrary.find_by_id("backwater")
	_assert.call(CardDeckFilter.theme_matches(base, ""), "no theme should pass every card")
	_assert.call(CardDeckFilter.theme_matches(base, CardDeckFilter.THEME_BASE), "base passes base")
	_assert.call(
		not CardDeckFilter.theme_matches(themed, CardDeckFilter.THEME_BASE),
		"a themed card is not base"
	)
	_assert.call(CardDeckFilter.theme_matches(themed, themed.set_id), "a card passes its own theme")
	_assert.call(not CardDeckFilter.theme_matches(base, themed.set_id), "base fails a theme")


func _test_theme_groups_follow_packs() -> void:
	var groups := CardDeckFilter.theme_groups()
	_assert.call(groups.size() == ShopCatalog.pack_ids().size(), "one group per published pack")
	for group in groups:
		for set_id in group["sets"]:
			_assert.call(
				not CardSetLibrary.card_ids(set_id).is_empty(),
				"a listed theme has cards: " + set_id
			)


func _test_almanac_groups_put_base_first_and_count_owned() -> void:
	var groups := AlmanacGroups.by_theme(CardLibrary.all_cards())
	_assert.call(str(groups[0]["set_id"]) == "", "base set should be first")
	_assert.call(str(groups[0]["name"]) == AlmanacGroups.BASE_NAME, "base heading name")
	var total := 0
	for group in groups:
		var cards: Array[CardData] = group["cards"]
		total += cards.size()
		for card in cards:
			_assert.call(card.set_id == str(group["set_id"]), "a card sits under its own theme")
	_assert.call(total == CardLibrary.all_cards().size(), "every card appears in exactly one group")
	var owned_ids := ["sand", "shield"]
	var base_cards: Array[CardData] = groups[0]["cards"]
	var owned := AlmanacGroups.owned_kinds(
		base_cards, func(card: CardData) -> int: return 1 if owned_ids.has(card.id) else 0
	)
	_assert.call(owned == 2, "owned kinds count only cards with a copy")
	_assert.call(AlmanacGroups.owned_text(3, 9) == "所持 3 / 9", "owned text format")


func _test_streak_counts_consecutive_days() -> void:
	DailyStreak.reset_for_test()
	var uid := "streak_test"
	DailyStreak.record(uid, "2026-12-30")
	_assert.call(DailyStreak.current(uid, "2026-12-30") == 1, "one day solved")
	DailyStreak.record(uid, "2026-12-31")
	DailyStreak.record(uid, "2027-01-01")
	_assert.call(DailyStreak.current(uid, "2027-01-01") == 3, "streak crosses month and year")
	DailyStreak.record(uid, "2027-01-01")
	_assert.call(DailyStreak.current(uid, "2027-01-01") == 3, "solving twice in a day counts once")
	_assert.call(DailyStreak.current(uid, "2027-01-02") == 3, "alive until the day ends unsolved")
	_assert.call(DailyStreak.current(uid, "2027-01-03") == 0, "a missed day breaks the streak")
	DailyStreak.record(uid, "2027-01-04")
	_assert.call(DailyStreak.current(uid, "2027-01-04") == 1, "a new streak starts at one")
	_assert.call(DailyStreak.current("other", "2027-01-04") == 0, "streaks are per account")
	DailyStreak.reset_for_test()


func _test_streak_note_hides_short_runs() -> void:
	DailyStreak.reset_for_test()
	var uid := "note_test"
	_assert.call(DailyStreak.note(uid, "2026-12-01").is_empty(), "no record shows nothing")
	DailyStreak.record(uid, "2026-12-01")
	_assert.call(DailyStreak.note(uid, "2026-12-01").is_empty(), "one day shows nothing")
	DailyStreak.record(uid, "2026-12-02")
	_assert.call(DailyStreak.note(uid, "2026-12-02") == "2日連続", "two days are shown")
	DailyStreak.reset_for_test()


func _test_bundle_offer_ends_with_a_set_theme() -> void:
	for seed_value in 30:
		var rng := RandomNumberGenerator.new()
		rng.seed = seed_value
		var run := SoloRun.create(CardCpuDecks.deck_ids()[seed_value % 8], 0, rng)
		var offer := run._build_bundle_offer(rng)
		_assert.call(offer.size() == SoloRun.BUNDLE_COUNT, "offer keeps its size")
		_assert.call(
			SoloBundleThemes.is_set_theme(str(offer[offer.size() - 1]["theme"])),
			"the last bundle is a set theme"
		)
		var strategy_cards := {}
		for i in offer.size():
			var theme := str(offer[i]["theme"])
			_assert.call(
				SoloBundleThemes.is_set_theme(theme) == (i == offer.size() - 1),
				"only the last bundle is a set theme"
			)
			for id in offer[i]["cards"]:
				var card := CardLibrary.find_by_id(str(id))
				_assert.call(card.rarity != CardEnums.Rarity.LEGENDARY, "no legend in a bundle")
				if SoloBundleThemes.is_set_theme(theme):
					_assert.call(
						not strategy_cards.has(id), "a set bundle repeats no card: " + str(id)
					)
				else:
					strategy_cards[id] = true
