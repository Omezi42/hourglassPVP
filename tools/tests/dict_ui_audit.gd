extends SceneTree
## キーワード辞書の合格基準(機械で測れるもの。`SandAudit`)を縦横で確かめる。
## あわせて、語を押すと中身が替わること、砂に立つ砂時計がその語を持つものだけで、押すと知らせることを見る。
## 引数 `-- landscape` / `-- portrait` で向きを絞る(省略で両方)。

const SETTLE_SECONDS := 0.5

## `SandAudit` より先に部品を読む(`SandAudit` から読み始めると、終了のときに Godot が落ちる)。
var _parts := SandWord
var _audit: SandAudit
var _stage: SubViewport
var _side := ""
var _portrait := false
var _expected := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	_audit = SandAudit.new()
	_stage = SubViewport.new()
	root.add_child(_stage)
	var args := OS.get_cmdline_user_args()
	for portrait: bool in [false, true]:
		if args.has("portrait" if not portrait else "landscape"):
			continue
		_portrait = portrait
		_side = "portrait" if portrait else "landscape"
		ScreenOrientation.force_portrait_for_test(portrait)
		_stage.size = ScreenOrientation.base_size()
		await _audit_screen()
	ScreenOrientation.force_portrait_for_test(false)
	_audit.finish()
	if _audit.checked != _expected:
		_audit.problems.append("測った画面が %d/%d しかない" % [_audit.checked, _expected])
	for line in _audit.problems:
		print(line)
	if _audit.problems.is_empty():
		print("dict ui audit passed")
	else:
		print("dict ui audit FAILED: %d" % _audit.problems.size())
	quit()


func _measure(name: String, screen: Control) -> void:
	await create_timer(SETTLE_SECONDS).timeout
	_expected += 1
	await _audit.check("%s/%s" % [_side, name], screen, _portrait)


func _expect(ok: bool, what: String) -> void:
	if not ok:
		_audit.problems.append("%s: %s" % [_side, what])


func _audit_screen() -> void:
	var screen := KeywordDictScreen.new()
	_stage.add_child(screen)
	SoundBank.wire_tree(screen)
	screen.visible = true
	screen.settle()
	screen.open()
	# 実演は対局画面そのもので、対局の監査が別に測る。
	screen._demo.stop()
	screen.face.remove_child(screen._demo)
	var entries := KeywordEntries.all_entries()
	var asked: Array[CardData] = []
	screen.card_requested.connect(func(card: CardData) -> void: asked.append(card))
	for i in entries.size():
		var title := KeywordEntries.title(entries[i])
		screen._words[i].pressed.emit()
		await _measure(title, screen)
		_expect(SandText.title_font(title) != TextGlyphs.ui_font(), "%s: 見出しの明朝に無い字がある" % title)
		var cards := KeywordEntries.cards_with(entries[i])
		var pieces: Array[CardData] = screen._dune._pieces.keys()
		_expect(not pieces.is_empty() or cards.is_empty(), "%s: 砂時計が1つも立たない" % title)
		for card in pieces:
			_expect(cards.has(card), "%s: 持たない %s が立つ" % [title, card.display_name])
			_expect(not card.is_spell, "%s: 砂術 %s が立つ" % [title, card.display_name])
		if not pieces.is_empty():
			screen._dune._pieces[pieces[0]].pressed.emit()
			_expect(asked.back() == pieces[0], "%s: 押しても図鑑を頼まない" % title)
	screen._demo.queue_free()
	screen.queue_free()
	await process_frame
