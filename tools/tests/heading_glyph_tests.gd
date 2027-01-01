extends RefCounted
## 見出しの明朝で描く名前と決まった文の字が、すべて見出し用のサブセットにあることを見る。
## 1字でも無いと、その行だけ本文用の書体になる(`UiFonts.display_font_for()`)。
## 人が入れる名前(デッキ名)は本文用へ落ちてよいので見ない。


func run(assert_true: Callable) -> void:
	var plain := TextGlyphs.ui_font()
	assert_true.call(UiFonts.display_font(plain) != plain, "見出しの明朝を読み込めない")
	var lacking := PackedStringArray()
	for text in _names() + _fixed():
		if UiFonts.display_font_for(text, plain) == plain:
			lacking.append(text)
	assert_true.call(lacking.is_empty(), "見出しの明朝に無い字がある: %s" % " / ".join(lacking))


## データから来る名前。カード・店の品・テーマ・関門・段位・組んであるデッキ。
static func _names() -> PackedStringArray:
	var names := PackedStringArray()
	for card in CardLibrary.all_cards():
		names.append(card.display_name)
		if not card.set_id.is_empty():
			names.append(CardSetLibrary.display_name(card.set_id))
	for item in ShopCatalog.items():
		names.append(ShopCatalog.item_name(item["kind"], item["id"]))
	for gate in SoloGateLibrary.all_gates() + SoloGateLibrary.all_bosses():
		names.append(gate.display_name)
	for tier in RankRules.ladder():
		names.append(RankRules.display_name(tier))
	for preset: Dictionary in CardPresetDecks.PRESETS + CardPresetDecks.TRIALS:
		names.append(preset["name"])
	return names


## いちばん大事な1手の板と、対戦待ちが終わったわけ・勝ちを告げる字。
static func _fixed() -> PackedStringArray:
	return [
		CardShopScreen.BUY,
		CardRankedMatchScreen.FAILED,
		CardRankedMatchScreen.UNSYNCED,
		CardRankedMatchScreen.AGAIN,
		FoeHpDisc.WON,
	]
