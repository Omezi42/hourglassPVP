extends RefCounted
## 収集の表示(GameDesign.md 9章・24章・27章)の検証。
## デッキ編集の絞り込みのテーマ / 図鑑のテーマ順の見出し / 今日の1問の連続日数 / 札の一言の段数。

## 札の文に数として出ない効果(「手札に戻る」「撃ち直す」「もう一度攻撃」)。
const NUMBERLESS := [
	CardEnums.EffectType.RECOVER_FROM_GRAVE,
	CardEnums.EffectType.RECAST_SPELL,
	CardEnums.EffectType.REFRESH_ATTACK,
]
## 手札の一言の1段と、場の一言の1かたまりに入る字の数(CardFaceInk の BRIEF_ROOM と駒の下の幅から)。
const BRIEF_WIDTH := CardFaceInk.BRIEF_ROOM / CardFaceInk.BRIEF_PX
const BOARD_WIDTH := 8.1
## 横の1行。奥の列(幅136px)に、いちばん小さい字(9px)で入る幅。
const BOARD_LINE_WIDTH := 15.0
## 効果を縮めるための言い換え(GameDesign.md 6章「札での書き方」)。
const COINED := ["運しだい", "届く", "化ける", "封じ", "配る", "ばらまく", "撃ち直", "贈"]

var _assert: Callable


func run(assert_true: Callable) -> void:
	_assert = assert_true
	_test_theme_filter_matches_by_set_id()
	_test_theme_groups_follow_packs()
	_test_almanac_groups_put_base_first_and_count_owned()
	_test_streak_counts_consecutive_days()
	_test_streak_note_hides_short_runs()
	_test_brief_fits_the_face()
	_test_every_card_says_what_it_does()
	_test_words_fit_their_places()
	_test_words_are_not_coined()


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


## 効果を持つ札が、仮の文(「出したとき 効果」)のまま出ない。文に書いた数が効果の数と合っている。
func _test_every_card_says_what_it_does() -> void:
	for card: CardData in CardLibrary.all_cards():
		var said_out := CardWords.as_text(card)
		_assert.call(not said_out.is_empty(), "%s はゲームの外へも文を出せる" % card.id)
		_assert.call(not CardWords.FOLD in said_out, "%s の外へ出す文に折り目が残らない" % card.id)
		if card.rules_text.is_empty():
			continue
		_assert.call(not card.brief_text.is_empty(), "%s の手札の一言がある" % card.id)
		_assert.call(not card.full_text.is_empty(), "%s の全文がある" % card.id)
		for effect in card.effects:
			if effect.effect_type in NUMBERLESS:
				continue
			var said := effect.value == 0 or str(effect.value) in card.full_text
			_assert.call(said, "%s の全文の数が効果と合う" % card.id)
		for word: String in CardWords.WHEN:
			_assert.call(not (word + ":") in card.full_text, "%s の札に分類名が出ない" % card.id)


## 手札の一言は、いちばん狭い札でも縮まずに入る。場の一言は2段に折れる。
func _test_words_fit_their_places() -> void:
	for card: CardData in CardLibrary.all_cards():
		for row in card.brief_text.split(CardWords.LINE, false):
			var wide := CardFaceType.plain_width(row)
			_assert.call(wide <= BRIEF_WIDTH, "%s の一言「%s」が長い(%.1f字)" % [card.id, row, wide])
		for part in CardWords.rows(card.board_text):
			var wide := CardFaceType.plain_width(part)
			_assert.call(wide <= BOARD_WIDTH, "%s の場の一言「%s」が長い(%.1f字)" % [card.id, part, wide])
		var line := CardFaceType.plain_width(CardWords.plain(card.board_text))
		_assert.call(line <= BOARD_LINE_WIDTH, "%s の場の一言が横の1行に長い(%.1f字)" % [card.id, line])


func _test_words_are_not_coined() -> void:
	var said := {"語の説明": str([CardWords.MEANING, CardWords.BRIEF, CardWords.STANDING])}
	for card: CardData in CardLibrary.all_cards():
		said[card.id] = card.brief_text + card.board_text + CardWords.plain(card.full_text)
	for id: String in said:
		for word: String in COINED:
			_assert.call(not word in said[id], "%s の文に「%s」がある" % [id, word])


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
