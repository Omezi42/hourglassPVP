extends RefCounted
## 収集の表示(GameDesign.md 9章・24章・27章)の検証。
## デッキ編集の絞り込みのテーマ / 図鑑のテーマ順の見出し / 今日の1問の連続日数 / 札の一言の段数。

var _assert: Callable


func run(assert_true: Callable) -> void:
	_assert = assert_true
	_test_theme_filter_matches_by_set_id()
	_test_theme_groups_follow_packs()
	_test_almanac_groups_put_base_first_and_count_owned()
	_test_streak_counts_consecutive_days()
	_test_streak_note_hides_short_runs()
	_test_brief_fits_the_face()
	_test_preset_cards_say_what_they_do()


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


## 手札の一言は2段まで。語の一言を並べて3段になるカードは、文が途中で切れるので `brief_text` を書く。
func _test_brief_fits_the_face() -> void:
	for card: CardData in CardLibrary.all_cards():
		var text := card.brief_text
		if text.is_empty():
			var words := card.keywords.map(func(k: int) -> String: return CardWords.BRIEF[k])
			text = CardWords.LINE.join(words)
		var rows := text.split(CardWords.LINE, false).size()
		_assert.call(rows <= CardWords.BRIEF_ROWS, "%s の手札の一言が2段に収まる" % card.id)


## 最初から持つデッキの札が、仮の文(「出したとき 効果」)のまま出ない。書いた数が効果の数と合っている。
func _test_preset_cards_say_what_they_do() -> void:
	for preset in CardPresetDecks.PRESETS:
		for card_id: String in preset["cards"]:
			var card := CardLibrary.find_by_id(card_id)
			if card.effects.is_empty():
				continue
			_assert.call(not card.brief_text.is_empty(), "%s の手札の一言がある" % card_id)
			_assert.call(not card.full_text.is_empty(), "%s の全文がある" % card_id)
			for effect in card.effects:
				var said := effect.value == 0 or str(effect.value) in card.full_text
				_assert.call(said, "%s の全文の数が効果と合う" % card_id)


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
