extends SceneTree
## 砂時計図鑑の合格基準(機械で測れるもの。`SandAudit`)を縦横で確かめる。
## あわせて、全カードの文が左の空に収まること・器を押すと替わること・見えている器しか作らないことを見る。
## 引数 `-- landscape` / `-- portrait` で向きを絞る(省略で両方)。

const SAVE := "user://audit_almanac.json"
## 測る画面の数(向きごと)。語の窓のぶんは別に数える。
const PER_SIDE := 6
## 砂丘が同時に持つ器の上限(見えている段と、その前後)。
const MAX_PIECES := 60
const SETTLE_SECONDS := 0.4
## 回した器が止まるまでの上限。
const TURN_LIMIT_MSEC := 4000

## `SandAudit` より先に部品を読む(`SandAudit` から読み始めると、終了のときに Godot が落ちる)。
var _parts := SandWord
var _audit: SandAudit
var _stage: SubViewport
var _side := ""
var _portrait := false


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	_audit = SandAudit.new()
	_stage = SubViewport.new()
	root.add_child(_stage)
	CardDeckSave.save_path = SAVE
	var args := OS.get_cmdline_user_args()
	var expected := 0
	for portrait: bool in [false, true]:
		if args.has("portrait" if not portrait else "landscape"):
			continue
		_portrait = portrait
		_side = "portrait" if portrait else "landscape"
		ScreenOrientation.force_portrait_for_test(portrait)
		_stage.size = ScreenOrientation.base_size()
		await _audit_screen()
		expected += PER_SIDE + KeywordEntries.all_entries().size()
	ScreenOrientation.force_portrait_for_test(false)
	_audit.finish()
	if _audit.checked != expected:
		_audit.problems.append("測った画面が %d/%d しかない" % [_audit.checked, expected])
	for line in _audit.problems:
		print(line)
	if _audit.problems.is_empty():
		print("almanac ui audit passed")
	else:
		print("almanac ui audit FAILED: %d" % _audit.problems.size())
	quit()


func _measure(name: String, screen: CardListScreen) -> void:
	await create_timer(SETTLE_SECONDS).timeout
	var tag := "%s/%s" % [_side, name]
	await _audit.check(tag, screen, _portrait)
	_audit.check_buried(tag, AlmanacDune.POSE)
	var made := screen._dune._pieces.size()
	if made > MAX_PIECES:
		_audit.problems.append("%s: 砂丘が器を%d個も作る" % [tag, made])


func _audit_screen() -> void:
	var screen := CardListScreen.new()
	_stage.add_child(screen)
	SoundBank.wire_tree(screen)
	screen.settle()
	screen.open()
	await _measure("コスト順", screen)
	_check_words(screen)
	await _check_picks(screen)
	await _check_turn(screen)
	screen._on_order_picked(CardListScreen.Order.THEME)
	await _measure("テーマ順", screen)
	var bar := screen._dune._scroll.get_v_scroll_bar()
	screen._dune._scroll.scroll_vertical = roundi((bar.max_value - bar.page) * 0.5)
	await _measure("テーマ順の途中", screen)
	screen._dune._scroll.scroll_vertical = roundi(bar.max_value)
	await _measure("テーマ順の終わり", screen)
	await _audit_windows(screen)
	screen.queue_free()
	await process_frame


## どのカードを選んでも、文が決めた範囲に収まるか。
func _check_words(screen: CardListScreen) -> void:
	var card_words := screen._card
	for card in CardLibrary.all_cards():
		card_words.show_card(card, false)
		if card_words.text_bottom > card_words._look.text.end.y:
			_audit.problems.append("%s: 「%s」の文が収まらない" % [_side, card.display_name])
	screen._stand(CardLibrary.find_by_id("stampede"))
	screen._dune.reveal(screen._selected)


## 器を押す → 飛んで立つ。続けて押したら、後のほうだけが立つ。
func _check_picks(screen: CardListScreen) -> void:
	await _measure("文の長いカード", screen)
	screen._dune._scroll.scroll_vertical = 0
	await process_frame
	var open: Array[AlmanacPiece] = []
	for piece: AlmanacPiece in screen._dune._pieces.values():
		if not piece.disabled and piece.card != screen._selected:
			open.append(piece)
	if open.size() < 2:
		_audit.problems.append("%s: 押せる器が無い" % _side)
		return
	var last := open[1].card
	open[0].pressed.emit()
	open[1].pressed.emit()
	await create_timer(VesselFlight.SECONDS * 2.0).timeout
	if screen._selected != last or screen._glass.card != last or screen._card.card != last:
		_audit.problems.append("%s: 後から押した器が立たない" % _side)
	await _measure("選び替え", screen)


## 大きい1枚は、返ると上下の砂が入れ替わる。返っている途中で別の1枚を立てても、まっすぐ立つ。
func _check_turn(screen: CardListScreen) -> void:
	var glass := screen._glass
	glass.stand(CardLibrary.find_by_id("tower"))
	var sand := glass._sand
	glass._swing.angle = PI * 0.7
	glass._swing.woke.emit()
	var limit := Time.get_ticks_msec() + TURN_LIMIT_MSEC
	while glass.is_processing() and Time.get_ticks_msec() < limit:
		await process_frame
	if glass._sand != Vector2(sand.y, sand.x) or glass.is_processing():
		_audit.problems.append("%s: 返しても上下の砂が入れ替わらない" % _side)
	glass.turn_over()
	await process_frame
	glass.stand(screen._selected)
	if glass._swing.angle != 0.0 or glass._swing.is_flipping():
		_audit.problems.append("%s: 返っている途中で替えると傾いたまま立つ" % _side)


func _audit_windows(screen: CardListScreen) -> void:
	for entry in KeywordEntries.all_entries():
		screen._words.open(entry)
		await create_timer(SandWindow.RISE_SECONDS + 0.05).timeout
		var tag := "%s/語 %s" % [_side, KeywordEntries.title(entry)]
		await _audit.check(tag, screen._words, _portrait)
		screen._words.close()
		await create_timer(SandWindow.SINK_SECONDS + 0.05).timeout
