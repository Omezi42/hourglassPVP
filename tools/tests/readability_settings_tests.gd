extends RefCounted

## 読みやすさの設定(GameDesign.md 9章)の検証。
## 文字の大きさ「大」が場のバッジへ効くことと、「演出を短く」の保存・尺の倍率、近い字と印のあいだのあき。
## 判定はハーネス側の_assert_trueをCallableで受け取って共有する。

## 横の自分の列の、場の一言の2段目の字の足元から、手札の札の上端まで。
const HAND_CLEARANCE := 14.0
## 菱形の縁取りの大きさと、名前の字の高さ(どちらも元の大きさに対する比)。
const RARITY_RIM := 1.36
const NAME_TALL := 0.82
## 縦の手番の板で、反転権の下線から下の段の字の頭まで。
const LINE_CLEARANCE := 3.0
## 縦の直前の手で、1件の字の右端から次の1件まで。
const ITEM_CLEARANCE := 8.0


func run(assert_true: Callable) -> void:
	_stat_badges(assert_true)
	_short_fx(assert_true)
	_own_row_clears_the_hand(assert_true)
	_rarity_clears_the_name(assert_true)
	_armed_line_clears_the_sides(assert_true)
	_attack_rows_keep_the_verb(assert_true)
	_version_clears_the_hand_and_the_menu(assert_true)
	_granted_notes_stay_readable(assert_true)


func _own_row_clears_the_hand(assert_true: Callable) -> void:
	var layout := CardMatchLayout.landscape()
	var view := CardView.new()
	view.label_scale = layout.label_scale
	var second := CardViewText.NOTE_FONT_SIZE.x * CardViewText.NOTE_LINE_PITCH
	var below := CardViewText.note_baseline(view) + second - CardView.FOOT_Y
	view.free()
	assert_true.call(
		layout.hand_top - (layout.own_foot.y + below) >= HAND_CLEARANCE,
		"the second note row of the own side should stay clear of the hand"
	)


func _rarity_clears_the_name(assert_true: Callable) -> void:
	var marked := CardLibrary.all_cards().filter(RarityPaint.marked)
	for large: bool in [false, true]:
		TextSize.set_for_test(large)
		for card: CardData in marked:
			var look := CardFaceInk.Look.new(card)
			var gem := CardFaceInk.spot(CardFaceInk.Part.RARITY, look, 0.0)
			var name_foot := CardFaceInk.spot(CardFaceInk.Part.NAME, look, 0.0).at.y
			var name_top := name_foot - CardFaceInk._name_px(card, CardFaceInk.NAME_PX) * NAME_TALL
			var gem_foot := gem.at.y + CardFaceInk.RARITY_HALF * RARITY_RIM
			assert_true.call(gem_foot < name_top, "%s の菱形が名前に触れない" % card.id)
	TextSize.set_for_test(false)


func _armed_line_clears_the_sides(assert_true: Callable) -> void:
	var rail := MatchRail.new()
	rail.place(CardMatchLayout.portrait_set())
	var mark := rail.flip
	var side_top := mark.dots_rect().get_center().y
	side_top += mark.side_font * (SandSlab.BASELINE - NAME_TALL)
	assert_true.call(
		side_top - mark.line_rect().end.y >= LINE_CLEARANCE, "縦で反転権を選んだときの下線が、下の段の「自分」に掛からない"
	)
	rail.free()


func _attack_rows_keep_the_verb(assert_true: Callable) -> void:
	var font := TextGlyphs.ui_font()
	var portrait := CardMatchLayout.portrait_set()
	for layout: CardMatchLayout in [CardMatchLayout.landscape(), portrait]:
		var px := layout.history_small_font
		var room := layout.history_room
		for card: CardData in CardLibrary.all_cards():
			var head := "相手 %s" % card.display_name
			var row := CardMatchActionHistory.fitted(head, px, room, CardMatchActionHistory.ATTACK)
			var width := font.get_string_size(row, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
			assert_true.call(
				row.ends_with(CardMatchActionHistory.ATTACK) and width <= room,
				"直前の手の「%s」が、何をした手かまで読める" % row
			)
	assert_true.call(
		portrait.history_step.x - portrait.history_indent - portrait.history_room >= ITEM_CLEARANCE,
		"縦の直前の手の字が、次の1件の線に触れない"
	)


func _version_clears_the_hand_and_the_menu(assert_true: Callable) -> void:
	var font := TextGlyphs.ui_font()
	var wide := CardMatchLayout.landscape()
	var tall := CardMatchLayout.portrait_set()
	var limits := {wide: wide.hand_area.position.x, tall: tall.menu_rect.position.x}
	for layout: CardMatchLayout in limits:
		var px := layout.version_font
		var text := GameVersion.display()
		var width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
		assert_true.call(
			layout.version_position.x + width < limits[layout],
			"the version should stay clear of the hand and the menu button"
		)


## 能力をいくつも足された駒の一言が、どのカードでも読める大きさで隣の駒の手前までに入る。
func _granted_notes_stay_readable(assert_true: Callable) -> void:
	var was_portrait := CardMatchLayout.current().portrait
	var fuse: CardEffectData = CardLibrary.find_by_id("fuseline").effects.back().granted_effect
	var view := CardView.new()
	view._font = TextGlyphs.ui_font()
	for portrait: bool in [false, true]:
		var layout := CardMatchLayout.choose(portrait)
		for opponent: bool in [false, true]:
			var row_scale := layout.row_scale(opponent)
			view.label_scale = layout.label_scale * layout.piece_scale / row_scale
			view.label_room = (
				(layout.row_pitch(opponent) - CardMatchArrange.LABEL_GAP) / row_scale
			)
			for card: CardData in CardLibrary.all_cards():
				if not card.is_spell:
					_check_granted_note(view, card, fuse, assert_true)
	view.shown = null
	view.free()
	CardMatchLayout.choose(was_portrait)


func _check_granted_note(
	view: CardView, card: CardData, fuse: CardEffectData, assert_true: Callable
) -> void:
	var unit := CardInstance.new(card)
	unit.grant_keyword(CardEnums.Keyword.GUARD)
	unit.grant_keyword(CardEnums.Keyword.GLASS)
	unit.grant_effect(fuse)
	view.shown = unit
	var note := CardViewText._fitted(view)
	assert_true.call(CardViewText._fits(view, note), "%s の一言が読める大きさで入る" % card.id)
	assert_true.call(note.contains(fuse.shown_board), "%s の足された効果が残る" % card.id)
	var words := CardWords.standing_words(unit)
	var cut := words.keys().any(
		func(word: String) -> bool:
			return words[word] != CardWords.Keep.SHOWN and not note.contains(word)
	)
	assert_true.call(note.ends_with(CardWords.MORE) == cut, "%s の続きを「…」で示す" % card.id)


func _stat_badges(assert_true: Callable) -> void:
	TextSize.set_for_test(false)
	assert_true.call(
		is_equal_approx(CardMatchLayout.landscape().stat_text_factor(), 1.0),
		"standard text size should leave the board badges alone"
	)
	TextSize.set_for_test(true)
	assert_true.call(
		is_equal_approx(CardMatchLayout.landscape().stat_text_factor(), TextSize.LARGE_FACTOR),
		"large text size should enlarge the landscape board badges"
	)
	var portrait_factor := CardMatchLayout.portrait_set().stat_text_factor()
	assert_true.call(
		portrait_factor > 1.0 and portrait_factor < TextSize.LARGE_FACTOR,
		"large text size should enlarge the portrait badges, but less than landscape"
	)
	TextSize.set_for_test(false)


## user://の実データを壊さないよう、控える → 書く → 戻す の往復にする。
func _short_fx(assert_true: Callable) -> void:
	var backup := FileAccess.get_file_as_string(ShortFx.SAVE_PATH)
	var had_file := FileAccess.file_exists(ShortFx.SAVE_PATH)

	ShortFx.set_for_test(false)
	assert_true.call(not ShortFx.is_on(), "short fx should default to off")
	assert_true.call(is_equal_approx(ShortFx.factor(), 1.0), "off should leave durations alone")
	assert_true.call(
		is_equal_approx(SignatureFxPlayer.rate(false), 1.0), "off keeps the first-time rate"
	)
	assert_true.call(
		is_equal_approx(SignatureFxPlayer.rate(true), SignatureFxPlayer.SHORT_RATE),
		"off keeps the repeat rate"
	)
	assert_true.call(
		is_equal_approx(SandGroove.break_seconds(), SandGroove.BREAK_SECONDS),
		"off keeps the breaking length of the health groove"
	)

	ShortFx.set_for_test(true)
	assert_true.call(is_equal_approx(ShortFx.factor(), 0.5), "on halves durations")
	assert_true.call(
		is_equal_approx(SignatureFxPlayer.rate(false), 0.5), "on halves the signature fx"
	)
	assert_true.call(
		is_equal_approx(SignatureFxPlayer.rate(true), SignatureFxPlayer.SHORT_RATE * 0.5),
		"on halves the repeat signature fx too"
	)
	assert_true.call(
		is_equal_approx(SandGroove.break_seconds(), SandGroove.BREAK_SECONDS * 0.5),
		"on halves the breaking of the health groove"
	)

	ShortFx.set_for_test(false)
	ShortFx.set_on(true)
	var file := FileAccess.open(ShortFx.SAVE_PATH, FileAccess.READ)
	var saved: Variant = JSON.parse_string(file.get_as_text())
	file.close()
	assert_true.call(
		saved is Dictionary and saved.get(ShortFx.KEY_ON) == true, "turning on should be saved"
	)

	ShortFx.set_for_test(false)
	if had_file:
		var restore := FileAccess.open(ShortFx.SAVE_PATH, FileAccess.WRITE)
		restore.store_string(backup)
		restore.close()
	else:
		DirAccess.remove_absolute(ShortFx.SAVE_PATH)
