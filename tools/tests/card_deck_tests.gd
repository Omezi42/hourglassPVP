extends RefCounted
## カードの一覧とデッキの検証。全カードの読み込み・並び・デッキコード・プリセット・共有用のデッキ表。

var _assert: Callable


func run(assert_true: Callable) -> void:
	_assert = assert_true
	_test_all_cards_load()
	_test_card_orders()
	_test_deck_code_round_trips()
	_test_preset_decks_are_legal()
	_test_deck_sheet_font_resolution()


func _test_all_cards_load() -> void:
	var cards := CardLibrary.all_cards()
	# 期待値を定数で持つと、カードを1枚足すたびにこのテストも書き換えることになる。
	# 守りたいのは「pck内で .tres が .tres.remap になっても全件読める」ことなので、
	# data/cards/ のファイル数と突き合わせる(Web版で0件になる不具合が出るのはここ)。
	var expected := _count_card_files()
	_assert.call(
		cards.size() == expected,
		"CardLibrary should load %d cards, got %d" % [expected, cards.size()]
	)
	for card in cards:
		_assert.call(card.cost > 0, "card %s should have a positive cost" % card.id)
		# 砂術は総量を持たない(GameDesign.md 6章)。持つのはコストと効果だけ。
		if card.is_spell:
			_assert.call(card.total_sand == 0, "spell %s should have no total" % card.id)
			_assert.call(not card.effects.is_empty(), "spell %s should have an effect" % card.id)
			continue
		_assert.call(card.total_sand > 0, "card %s should have a positive total" % card.id)
		# 初期攻撃力は総量未満に限る(GameDesign.md 7章)。
		_assert.call(
			card.initial_attack >= 0 and card.initial_attack < card.total_sand,
			"card %s should keep initial attack below its total" % card.id
		)


## 一覧の並び替え(GameDesign.md 9章)。コスト順・追加順のどちらも全件を返し、
## 追加順の番号が重複しないことを見る(重複するとどちらが先か決まらない)。
func _test_card_orders() -> void:
	var total := CardLibrary.all_cards().size()
	var by_cost := CardLibrary.sorted_by_cost()
	var by_pool := CardLibrary.sorted_by_pool_index()
	_assert.call(by_cost.size() == total, "sorted_by_cost should return every card")
	_assert.call(by_pool.size() == total, "sorted_by_pool_index should return every card")
	for i in range(1, by_cost.size()):
		_assert.call(
			by_cost[i - 1].cost <= by_cost[i].cost, "sorted_by_cost should be ascending at %d" % i
		)
	var seen: Dictionary = {}
	for card in by_pool:
		_assert.call(card.pool_index > 0, "card %s should have a pool_index" % card.id)
		_assert.call(
			not seen.has(card.pool_index),
			"pool_index %d is used twice (%s)" % [card.pool_index, card.id]
		)
		seen[card.pool_index] = true


## data/cards/ に置かれている**集められる**カードの数。エクスポート後は `.tres.remap` に
## なるため、`.remap` を取り除いた名前で数える(CardLibrary と同じ判定)。
## トークンは all_cards() が返さないので、ここでも数えない。
func _count_card_files() -> int:
	var dir := DirAccess.open("res://data/cards")
	if dir == null:
		return 0
	var found := 0
	for file in dir.get_files():
		var base := file.trim_suffix(".remap")
		if not base.ends_with(".tres"):
			continue
		var card: CardData = load("res://data/cards/" + base)
		if card != null and not card.is_token:
			found += 1
	return found


## デッキの中身は指紋・テキストのどちらでも往復できること、壊れた入力で例外を
## 出さないこと(GameDesign.md 9章)。画面へ出す8桁のコードは中身を持たないため、
## ここで測るのは預ける中身そのものになる。
func _test_deck_code_round_trips() -> void:
	for preset in CardPresetDecks.PRESETS:
		var deck := CardPresetDecks.deck_of(preset["id"])
		var before := CardLibrary.ids_from_deck(deck)
		before.sort()
		for back: Array in [
			CardDeckCode.deck_from_fingerprint(CardDeckCode.fingerprint(deck)),
			CardDeckCode.from_text(CardDeckCode.to_text(deck))
		]:
			_assert.call(
				back.size() == MatchState.DECK_SIZE,
				"decoding %s should give %d cards" % [preset["id"], MatchState.DECK_SIZE]
			)
			var after := CardLibrary.ids_from_deck(back)
			after.sort()
			_assert.call(before == after, "decoding %s should give the same cards" % preset["id"])
	for broken in ["", "HG1-", "HG1-!!!!", "nope", "HG1-QUJD", "HG1-AAAAAAAAAAAA"]:
		_assert.call(
			CardDeckCode.deck_from_fingerprint(broken).is_empty(),
			"a broken fingerprint should decode to nothing"
		)
	for broken_text in ["", "sand", "sand*99", "nosuchcard*2", "sand*2"]:
		_assert.call(
			CardDeckCode.from_text(broken_text).is_empty(),
			"a broken deck text should decode to nothing"
		)
	# 8桁の数字であること(DeckCodeService が発行する形)。
	var issued := DeckCodeService.random_code()
	_assert.call(
		issued.length() == DeckCodeService.CODE_LENGTH and issued.is_valid_int(),
		"a deck code should be %d digits" % DeckCodeService.CODE_LENGTH
	)
	_assert.call(
		RoomMatch.random_code().length() == RoomMatch.CODE_LENGTH,
		"a room code should be %d digits" % RoomMatch.CODE_LENGTH
	)


## 用意されたデッキはどれも30枚・同名の上限までに収まり、顔の砂時計が中に入っていること(GameDesign.md 18章)。
func _test_preset_decks_are_legal() -> void:
	for preset: Dictionary in CardPresetDecks.PRESETS + CardPresetDecks.TRIALS:
		var deck := CardPresetDecks.deck_of(preset["id"])
		var face := CardLibrary.find_by_id(preset["face"])
		_assert.call(deck.has(face), "preset %s should hold its face" % preset["id"])
		_assert.call(
			deck.size() == MatchState.DECK_SIZE,
			"preset %s should hold %d cards" % [preset["id"], MatchState.DECK_SIZE]
		)
		for card: CardData in deck:
			_assert.call(
				deck.count(card) <= CardOwnership.cap(card),
				"preset %s should not hold too many copies of %s" % [preset["id"], card.id]
			)


## 共有用のデッキ表がSubViewport内でも日本語フォント(ZenKakuGothicNew)を正しく参照できるか検証する。
func _test_deck_sheet_font_resolution() -> void:
	var viewport := SubViewport.new()
	var sheet := CardDeckSheet.new()
	viewport.add_child(sheet)
	var tree := Engine.get_main_loop() as SceneTree
	if tree != null and tree.root != null:
		tree.root.add_child(viewport)
	var font: Font = sheet.get_theme_default_font()
	_assert.call(font != null, "deck sheet should resolve a default font")
	_assert.call(
		font != ThemeDB.fallback_font,
		"deck sheet font must not fall back to empty engine fallback font"
	)
	_assert.call(
		font.has_char("砂".unicode_at(0)),
		"resolved font must contain Japanese kanji glyphs (e.g. 砂)"
	)
	_assert.call(
		font.has_char("ア".unicode_at(0)),
		"resolved font must contain Japanese katakana glyphs (e.g. ア)"
	)
	if viewport.get_parent() != null:
		viewport.get_parent().remove_child(viewport)
	viewport.free()
