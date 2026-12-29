extends RefCounted
## 端末に覚えておくものの検証。保存したデッキ・切断から戻る対局・戦績。

var _assert: Callable


func run(assert_true: Callable) -> void:
	_assert = assert_true
	_test_card_deck_save_round_trips()
	_test_online_resume_store_round_trips()
	_test_match_stats_accumulate()


## デッキの保存と読み込み。実データを壊さないよう、必ずバックアップ→上書き→復元で往復する。
func _test_card_deck_save_round_trips() -> void:
	var backup := ""
	var had_file := FileAccess.file_exists(CardDeckSave.save_path)
	if had_file:
		backup = FileAccess.open(CardDeckSave.save_path, FileAccess.READ).get_as_text()

	var default_deck := CardDeckSave.default_deck()
	_assert.call(
		default_deck.size() == MatchState.DECK_SIZE,
		"the default deck should hold exactly %d cards" % MatchState.DECK_SIZE
	)
	for card in default_deck:
		var copies := 0
		for entry in default_deck:
			if entry == card:
				copies += 1
		_assert.call(copies <= CardDeckSave.COPY_LIMIT, "the default deck must obey the copy limit")

	var deck: Array = []
	for i in MatchState.DECK_SIZE:
		deck.append(CardLibrary.all_cards()[i % 10])
	# デッキは何個でも保存でき、対局で使うものは選択の初期値として覚える(GameDesign.md 9章)。
	CardDeckSave.save_decks([])
	CardDeckSave.add_deck("いち", deck)
	CardDeckSave.add_deck("に", CardDeckSave.default_deck())
	var decks := CardDeckSave.list_decks()
	_assert.call(decks.size() == 2, "both saved decks should load back")
	_assert.call(
		CardLibrary.ids_from_deck(decks[0]["cards"]) == CardLibrary.ids_from_deck(deck),
		"a saved deck should load back unchanged"
	)
	CardDeckSave.set_selected_index(1)
	_assert.call(
		(
			CardLibrary.ids_from_deck(CardDeckSave.selected_deck())
			== CardLibrary.ids_from_deck(CardDeckSave.default_deck())
		),
		"the selected deck should be the one the picker confirmed"
	)
	CardDeckSave.move_deck(0, 1)
	_assert.call(
		CardDeckSave.list_decks()[1]["name"] == "いち", "reordering should swap the two decks"
	)
	CardDeckSave.remove_deck(0)
	_assert.call(CardDeckSave.list_decks().size() == 1, "deleting should drop exactly one deck")
	_assert.call(
		CardDeckSave.selected_index() == 0,
		"the selection should fall back into range after a delete"
	)

	if had_file:
		FileAccess.open(CardDeckSave.save_path, FileAccess.WRITE).store_string(backup)
	else:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(CardDeckSave.save_path))


## 切断からの復帰(GameDesign.md 11章)で覚えておく内容の往復。
## `user://` の実データを壊さないよう、既存の中身を控えてから書き、最後に戻す。
func _test_online_resume_store_round_trips() -> void:
	var backup := ""
	var had_file := FileAccess.file_exists(OnlineResume.SAVE_PATH)
	if had_file:
		var file := FileAccess.open(OnlineResume.SAVE_PATH, FileAccess.READ)
		if file != null:
			backup = file.get_as_text()
			file.close()

	OnlineResume.clear()
	_assert.call(OnlineResume.pending().is_empty(), "no match should be remembered after clear")
	OnlineResume.remember("m_test", MatchState.Side.B, true, "uid-foe")
	var record := OnlineResume.pending()
	_assert.call(record.get("match_id", "") == "m_test", "the match id should round trip")
	_assert.call(int(record.get("side", -1)) == MatchState.Side.B, "the side should round trip")
	_assert.call(bool(record.get("is_room", false)), "the match kind should round trip")
	OnlineResume.clear()
	_assert.call(OnlineResume.pending().is_empty(), "clearing should forget the match")

	if had_file:
		var file := FileAccess.open(OnlineResume.SAVE_PATH, FileAccess.WRITE)
		if file != null:
			file.store_string(backup)
			file.close()


## 戦績(GameDesign.md 19章)。`reset_for_test()` を通すため `user://` へは書かない。
func _test_match_stats_accumulate() -> void:
	MatchStats.reset_for_test({})
	var deck := CardPresetDecks.basic()
	MatchStats.record("uid-a", CurrencyRules.MatchKind.CPU, true, 20, deck)
	MatchStats.record("uid-a", CurrencyRules.MatchKind.CPU, false, 30, deck)
	MatchStats.record("uid-a", CurrencyRules.MatchKind.RANDOM, true, 10, deck)
	MatchStats.record("uid-b", CurrencyRules.MatchKind.CPU, true, 40, deck)

	var all := MatchStats.totals("uid-a")
	_assert.call(int(all["games"]) == 3, "the owner should have three games")
	_assert.call(int(all["wins"]) == 2, "the owner should have two wins")
	_assert.call(int(all["turns"]) == 60, "turns should add up")
	var cpu := MatchStats.totals("uid-a", CurrencyRules.MatchKind.CPU)
	_assert.call(int(cpu["games"]) == 2, "cpu games should be counted apart")
	var other := MatchStats.totals("uid-b")
	_assert.call(int(other["games"]) == 1, "accounts should not share their records")

	var decks := MatchStats.decks("uid-a")
	_assert.call(decks.size() == 1, "the same build should be one deck row")
	_assert.call(int(decks[0]["games"]) == 3, "the build should show three games")
