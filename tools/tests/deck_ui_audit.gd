extends SceneTree
## デッキ一覧・デッキ編集・みんなのデッキの合格基準(機械で測れるもの。`SandAudit`)を、中身の違う場面ごとに縦横で確かめる。
## あわせて、札を押すと1枚入り、砂の器を押すと1枚戻ることと、一覧が見えているものしか作らないこと、
## 紹介を押すとその1件が開き、「デッキに追加」で自分のデッキが1つ増えることを見る。
## 引数 `-- landscape` / `-- portrait` で向きを絞る(省略で両方)。

## 読み込みが終わらない場面を作る(鳴らさない)。
signal never

const SAVE := "user://audit_decks.json"
const LONG_NAME := "まわれまわれ砂の時計"
## 一覧を開いたときのデッキの数。
const COUNTS: Array[int] = [0, 1, 4, 9]
const PER_SIDE := 22
## 一覧が同時に持つ札の上限(見えている段と、その前後)。
const MAX_TILES := 45
## みんなのデッキの一覧が同時に持つ尾根の上限。
const MAX_RIDGES := 8
const LONG_AUTHOR := "すなどけいのまもりびとたちよ"
const COMMENT_LIMIT := 200
const EXCERPT_STEP := 7
const SENTENCE := "このデッキは序盤をシールドで受けて、中盤にゲートを2枚並べます。"
const SETTLE_SECONDS := 0.4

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
		await _audit_list()
		await _audit_editor()
		await _audit_intros()
		await _audit_intro_deck()
		expected += PER_SIDE
	ScreenOrientation.force_portrait_for_test(false)
	_audit.finish()
	if _audit.checked != expected:
		_audit.problems.append("測った画面が %d/%d しかない" % [_audit.checked, expected])
	for line in _audit.problems:
		print(line)
	if _audit.problems.is_empty():
		print("deck ui audit passed")
	else:
		print("deck ui audit FAILED: %d" % _audit.problems.size())
	quit()


func _write(count: int) -> void:
	var decks := []
	for i in count:
		var cards := _own(CardLibrary.sorted_by_cost(), i)
		if i == 1:
			# 持っていないカードの入ったデッキ。
			cards = CardLibrary.sorted_by_cost().slice(0, MatchState.DECK_SIZE)
		var ids := cards.map(func(card: CardData) -> String: return card.id)
		decks.append({"name": LONG_NAME.left(CardDeckSave.NAME_LIMIT), "ids": ids})
	var file := FileAccess.open(SAVE, FileAccess.WRITE)
	file.store_string(JSON.stringify({"decks": decks, "selected": 0}))
	file.close()


## 持っているカードで組んだ30枚。`skip` で中身をずらす。
static func _own(pool: Array[CardData], skip: int) -> Array:
	var cards := []
	for card in pool.slice(skip) + pool.slice(0, skip):
		for i in AccountService.deck_limit(card):
			if cards.size() < MatchState.DECK_SIZE:
				cards.append(card)
	return cards


func _open(screen: SandScreen) -> void:
	screen.visible = true
	_stage.add_child(screen)
	SoundBank.wire_tree(screen)
	screen.settle()


func _measure(name: String, screen: SandScreen, pose: String) -> void:
	var tag := "%s/%s" % [_side, name]
	# 並びが滑り終わってから測る。
	await create_timer(SETTLE_SECONDS).timeout
	await _audit.check(tag, screen, _portrait)
	_audit.check_buried(tag, pose)


func _audit_list() -> void:
	for count in COUNTS:
		_write(count)
		var screen := CardDeckListScreen.new()
		_open(screen)
		screen.open_manage()
		await _measure("一覧 %d個" % count, screen, DeckDune.POSE)
		if count == COUNTS.back():
			screen._sort(true)
			await _measure("並び替え", screen, DeckDune.POSE)
			screen._sort(false)
			screen.open_pick()
			await _measure("使うデッキを選ぶ", screen, DeckDune.POSE)
			await _audit_peek(screen)
		screen.queue_free()
		await process_frame


func _audit_peek(screen: CardDeckListScreen) -> void:
	screen._open_peek()
	await _audit.check("%s/30枚を見る" % _side, screen._peek, _portrait)


func _audit_editor() -> void:
	_write(1)
	var screen := CardDeckEditorScreen.new()
	_open(screen)
	await _measure("編集 空", screen, CardDeckEditorScreen.POSE)
	await _check_moves(screen)
	screen.open(0)
	await _measure("編集 30枚", screen, CardDeckEditorScreen.POSE)
	screen._set_deck(CardLibrary.sorted_by_cost().slice(0, MatchState.DECK_SIZE))
	await _measure("編集 30種", screen, CardDeckEditorScreen.POSE)
	screen._filter._set_and_tell(&"_cost", 3)
	await _measure("編集 絞り込み", screen, CardDeckEditorScreen.POSE)
	screen.queue_free()
	await process_frame


## 札を砂丘へ運ぶ → 場所が空く → 一覧の側へ戻して離すとやめる → 砂丘で離すと入る。
func _check_carry(screen: CardDeckEditorScreen, tile: CardTile) -> void:
	var at := tile.get_global_rect().get_center()
	var sand := screen._bed.get_global_rect().get_center()
	screen._wall.lifted.emit(tile, at)
	_carry_to(screen, sand)
	if screen._bed.piece_of(tile.card) == null or not screen._deck.is_empty():
		_audit.problems.append("%s: 砂丘の上へ運んでも場所だけが空かない" % _side)
	_carry_to(screen, at)
	_let_go(screen)
	if screen._bed.piece_of(tile.card) != null or not screen._deck.is_empty():
		_audit.problems.append("%s: 一覧の側で離してもやめられない" % _side)
	screen._wall.lifted.emit(tile, at)
	_carry_to(screen, sand)
	_let_go(screen)
	if screen._deck != [tile.card] or screen._carry.is_carrying():
		_audit.problems.append("%s: 砂丘で離しても入らない" % _side)
	await create_timer(VesselFlight.SECONDS + DeckCarry.BACK_SECONDS).timeout
	await _check_pull(screen, tile.card, at, sand)


## 砂丘の器を引き抜く → 砂丘で離すと元へ立つ → 途中でやめても残る → 一覧の側で離すと外れる。
func _check_pull(
	screen: CardDeckEditorScreen, card: CardData, wall: Vector2, sand: Vector2
) -> void:
	_pull(screen, card, sand)
	_let_go(screen)
	await create_timer(VesselFlight.SECONDS + DeckPiece.RISE_SECONDS).timeout
	_expect_seated(screen, card, "砂丘で離しても元へ立たない")
	_pull(screen, card, sand)
	_carry_to(screen, wall)
	if screen._bed.piece_of(card) != null:
		_audit.problems.append("%s: 引き抜いても砂丘の場所が詰まらない" % _side)
	screen._carry.cancel()
	await create_timer(DeckPiece.RISE_SECONDS * 2.0).timeout
	_expect_seated(screen, card, "引き抜くのをやめると、器が残らない")
	_pull(screen, card, sand)
	_carry_to(screen, wall)
	_let_go(screen)
	if not screen._deck.is_empty() or screen._carry.is_carrying():
		_audit.problems.append("%s: 一覧の側で離しても外れない" % _side)
	await create_timer(DeckCarry.BACK_SECONDS * 2.0).timeout


static func _pull(screen: CardDeckEditorScreen, card: CardData, at: Vector2) -> void:
	screen._bed.lifted.emit(screen._bed.piece_of(card), at)


func _expect_seated(screen: CardDeckEditorScreen, card: CardData, what: String) -> void:
	var piece := screen._bed.piece_of(card)
	if screen._deck != [card] or piece == null or piece._rise < 0.99:
		_audit.problems.append("%s: %s" % [_side, what])


static func _carry_to(screen: CardDeckEditorScreen, to: Vector2) -> void:
	var motion := InputEventMouseMotion.new()
	motion.position = to
	screen._carry._input(motion)


static func _let_go(screen: CardDeckEditorScreen) -> void:
	var button := InputEventMouseButton.new()
	button.button_index = MOUSE_BUTTON_LEFT
	screen._carry._input(button)


## 札を押す → 1枚入る → 砂の器を押す → 戻る。
func _check_moves(screen: CardDeckEditorScreen) -> void:
	var tiles := screen._wall._tiles
	if tiles.size() > MAX_TILES:
		_audit.problems.append("%s: 一覧が札を%d枚も作る" % [_side, tiles.size()])
	for tile: CardTile in tiles.values():
		if not tile.can_add():
			continue
		tile.pressed.emit()
		if screen._deck != [tile.card] or tile.count != 1:
			_audit.problems.append("%s: 札を押しても入らない" % _side)
		await create_timer(VesselFlight.SECONDS).timeout
		await _measure("編集 1枚", screen, CardDeckEditorScreen.POSE)
		screen._bed.piece_of(tile.card).pressed.emit()
		if not screen._deck.is_empty() or tile.count != 0:
			_audit.problems.append("%s: 砂の器を押しても戻らない" % _side)
		await _check_carry(screen, tile)
		return
	_audit.problems.append("%s: 入れられる札が見えていない" % _side)


## 紹介1件。コメントは `length` 字。`breaks` のときは文ごとに改行する。
static func _intro(length: int, breaks := false) -> Dictionary:
	var sentence := SENTENCE + ("\n" if breaks else "")
	return {
		"name": LONG_NAME.left(CardDeckSave.NAME_LIMIT),
		"author_name": LONG_AUTHOR.left(AccountService.DISPLAY_NAME_MAX_LENGTH),
		"comment": sentence.repeat(ceili(COMMENT_LIMIT / float(SENTENCE.length()))).left(length),
		"created_at": 0,
		# 前から30枚は、持っていないカードを含む。
		"cards": CardLibrary.sorted_by_cost().slice(0, MatchState.DECK_SIZE),
	}


func _audit_intros() -> void:
	_check_excerpt_rows()
	var many := []
	for i in DeckIntroService.LIMIT:
		many.append(_intro([COMMENT_LIMIT, 0, SENTENCE.length()][i % 3]))
	var cases := {
		"待ち":
		## デッキ一覧・デッキ編集・みんなのデッキの合格基準(機械で測れるもの。`SandAudit`)を、中身の違う場面ごとに縦横で確かめる。
		## あわせて、札を押すと1枚入り、砂の器を押すと1枚戻ることと、一覧が見えているものしか作らないこと、
		## 紹介を押すとその1件が開き、「デッキに追加」で自分のデッキが1つ増えることを見る。
		## 引数 `-- landscape` / `-- portrait` で向きを絞る(省略で両方)。
		## 読み込みが終わらない場面を作る(鳴らさない)。
		## 一覧を開いたときのデッキの数。
		## 一覧が同時に持つ札の上限(見えている段と、その前後)。
		## みんなのデッキの一覧が同時に持つ尾根の上限。
		## `SandAudit` より先に部品を読む(`SandAudit` から読み始めると、終了のときに Godot が落ちる)。
		# 持っていないカードの入ったデッキ。
		## 持っているカードで組んだ30枚。`skip` で中身をずらす。
		# 並びが滑り終わってから測る。
		## 札を押す → 1枚入る → 砂の器を押す → 戻る。
		## 紹介1件。コメントは `length` 字。`breaks` のときは文ごとに改行する。
		# 前から30枚は、持っていないカードを含む。
		## デッキ一覧・デッキ編集・みんなのデッキの合格基準(機械で測れるもの。`SandAudit`)を、中身の違う場面ごとに縦横で確かめる。
		## あわせて、札を押すと1枚入り、砂の器を押すと1枚戻ることと、一覧が見えているものしか作らないこと、
		## 紹介を押すとその1件が開き、「デッキに追加」で自分のデッキが1つ増えることを見る。
		## 引数 `-- landscape` / `-- portrait` で向きを絞る(省略で両方)。
		## 読み込みが終わらない場面を作る(鳴らさない)。
		## 一覧を開いたときのデッキの数。
		## 一覧が同時に持つ札の上限(見えている段と、その前後)。
		## みんなのデッキの一覧が同時に持つ尾根の上限。
		## `SandAudit` より先に部品を読む(`SandAudit` から読み始めると、終了のときに Godot が落ちる)。
		# 持っていないカードの入ったデッキ。
		## 持っているカードで組んだ30枚。`skip` で中身をずらす。
		# 並びが滑り終わってから測る。
		## 札を押す → 1枚入る → 砂の器を押す → 戻る。
		## 紹介1件。コメントは `length` 字。`breaks` のときは文ごとに改行する。
		# 前から30枚は、持っていないカードを含む。
		## デッキ一覧・デッキ編集・みんなのデッキの合格基準(機械で測れるもの。`SandAudit`)を、中身の違う場面ごとに縦横で確かめる。
		## あわせて、札を押すと1枚入り、砂の器を押すと1枚戻ることと、一覧が見えているものしか作らないこと、
		## 紹介を押すとその1件が開き、「デッキに追加」で自分のデッキが1つ増えることを見る。
		## 引数 `-- landscape` / `-- portrait` で向きを絞る(省略で両方)。
		## 読み込みが終わらない場面を作る(鳴らさない)。
		## 一覧を開いたときのデッキの数。
		## 一覧が同時に持つ札の上限(見えている段と、その前後)。
		## みんなのデッキの一覧が同時に持つ尾根の上限。
		## `SandAudit` より先に部品を読む(`SandAudit` から読み始めると、終了のときに Godot が落ちる)。
		# 持っていないカードの入ったデッキ。
		## 持っているカードで組んだ30枚。`skip` で中身をずらす。
		# 並びが滑り終わってから測る。
		## 札を押す → 1枚入る → 砂の器を押す → 戻る。
		## 紹介1件。コメントは `length` 字。`breaks` のときは文ごとに改行する。
		# 前から30枚は、持っていないカードを含む。
		## デッキ一覧・デッキ編集・みんなのデッキの合格基準(機械で測れるもの。`SandAudit`)を、中身の違う場面ごとに縦横で確かめる。
		## あわせて、札を押すと1枚入り、砂の器を押すと1枚戻ることと、一覧が見えているものしか作らないこと、
		## 紹介を押すとその1件が開き、「デッキに追加」で自分のデッキが1つ増えることを見る。
		## 引数 `-- landscape` / `-- portrait` で向きを絞る(省略で両方)。
		## 読み込みが終わらない場面を作る(鳴らさない)。
		## 一覧を開いたときのデッキの数。
		## 一覧が同時に持つ札の上限(見えている段と、その前後)。
		## みんなのデッキの一覧が同時に持つ尾根の上限。
		## `SandAudit` より先に部品を読む(`SandAudit` から読み始めると、終了のときに Godot が落ちる)。
		# 持っていないカードの入ったデッキ。
		## 持っているカードで組んだ30枚。`skip` で中身をずらす。
		# 並びが滑り終わってから測る。
		## 札を押す → 1枚入る → 砂の器を押す → 戻る。
		## 紹介1件。コメントは `length` 字。`breaks` のときは文ごとに改行する。
		# 前から30枚は、持っていないカードを含む。
		## デッキ一覧・デッキ編集・みんなのデッキの合格基準(機械で測れるもの。`SandAudit`)を、中身の違う場面ごとに縦横で確かめる。
		## あわせて、札を押すと1枚入り、砂の器を押すと1枚戻ることと、一覧が見えているものしか作らないこと、
		## 紹介を押すとその1件が開き、「デッキに追加」で自分のデッキが1つ増えることを見る。
		## 引数 `-- landscape` / `-- portrait` で向きを絞る(省略で両方)。
		## 読み込みが終わらない場面を作る(鳴らさない)。
		## 一覧を開いたときのデッキの数。
		## 一覧が同時に持つ札の上限(見えている段と、その前後)。
		## みんなのデッキの一覧が同時に持つ尾根の上限。
		## `SandAudit` より先に部品を読む(`SandAudit` から読み始めると、終了のときに Godot が落ちる)。
		# 持っていないカードの入ったデッキ。
		## 持っているカードで組んだ30枚。`skip` で中身をずらす。
		# 並びが滑り終わってから測る。
		## 札を押す → 1枚入る → 砂の器を押す → 戻る。
		## 紹介1件。コメントは `length` 字。`breaks` のときは文ごとに改行する。
		# 前から30枚は、持っていないカードを含む。
		## デッキ一覧・デッキ編集・みんなのデッキの合格基準(機械で測れるもの。`SandAudit`)を、中身の違う場面ごとに縦横で確かめる。
		## あわせて、札を押すと1枚入り、砂の器を押すと1枚戻ることと、一覧が見えているものしか作らないこと、
		## 紹介を押すとその1件が開き、「デッキに追加」で自分のデッキが1つ増えることを見る。
		## 引数 `-- landscape` / `-- portrait` で向きを絞る(省略で両方)。
		## 読み込みが終わらない場面を作る(鳴らさない)。
		## 一覧を開いたときのデッキの数。
		## 一覧が同時に持つ札の上限(見えている段と、その前後)。
		## みんなのデッキの一覧が同時に持つ尾根の上限。
		## `SandAudit` より先に部品を読む(`SandAudit` から読み始めると、終了のときに Godot が落ちる)。
		# 持っていないカードの入ったデッキ。
		## 持っているカードで組んだ30枚。`skip` で中身をずらす。
		# 並びが滑り終わってから測る。
		## 札を押す → 1枚入る → 砂の器を押す → 戻る。
		## 紹介1件。コメントは `length` 字。`breaks` のときは文ごとに改行する。
		# 前から30枚は、持っていないカードを含む。
		## デッキ一覧・デッキ編集・みんなのデッキの合格基準(機械で測れるもの。`SandAudit`)を、中身の違う場面ごとに縦横で確かめる。
		## あわせて、札を押すと1枚入り、砂の器を押すと1枚戻ることと、一覧が見えているものしか作らないこと、
		## 紹介を押すとその1件が開き、「デッキに追加」で自分のデッキが1つ増えることを見る。
		## 引数 `-- landscape` / `-- portrait` で向きを絞る(省略で両方)。
		## 読み込みが終わらない場面を作る(鳴らさない)。
		## 一覧を開いたときのデッキの数。
		## 一覧が同時に持つ札の上限(見えている段と、その前後)。
		## みんなのデッキの一覧が同時に持つ尾根の上限。
		## `SandAudit` より先に部品を読む(`SandAudit` から読み始めると、終了のときに Godot が落ちる)。
		# 持っていないカードの入ったデッキ。
		## 持っているカードで組んだ30枚。`skip` で中身をずらす。
		# 並びが滑り終わってから測る。
		## 札を押す → 1枚入る → 砂の器を押す → 戻る。
		## 紹介1件。コメントは `length` 字。`breaks` のときは文ごとに改行する。
		# 前から30枚は、持っていないカードを含む。
		## デッキ一覧・デッキ編集・みんなのデッキの合格基準(機械で測れるもの。`SandAudit`)を、中身の違う場面ごとに縦横で確かめる。
		## あわせて、札を押すと1枚入り、砂の器を押すと1枚戻ることと、一覧が見えているものしか作らないこと、
		## 紹介を押すとその1件が開き、「デッキに追加」で自分のデッキが1つ増えることを見る。
		## 引数 `-- landscape` / `-- portrait` で向きを絞る(省略で両方)。
		## 読み込みが終わらない場面を作る(鳴らさない)。
		## 一覧を開いたときのデッキの数。
		## 一覧が同時に持つ札の上限(見えている段と、その前後)。
		## みんなのデッキの一覧が同時に持つ尾根の上限。
		## `SandAudit` より先に部品を読む(`SandAudit` から読み始めると、終了のときに Godot が落ちる)。
		# 持っていないカードの入ったデッキ。
		## 持っているカードで組んだ30枚。`skip` で中身をずらす。
		# 並びが滑り終わってから測る。
		## 札を押す → 1枚入る → 砂の器を押す → 戻る。
		## 紹介1件。コメントは `length` 字。`breaks` のときは文ごとに改行する。
		# 前から30枚は、持っていないカードを含む。
		## デッキ一覧・デッキ編集・みんなのデッキの合格基準(機械で測れるもの。`SandAudit`)を、中身の違う場面ごとに縦横で確かめる。
		## あわせて、札を押すと1枚入り、砂の器を押すと1枚戻ることと、一覧が見えているものしか作らないこと、
		## 紹介を押すとその1件が開き、「デッキに追加」で自分のデッキが1つ増えることを見る。
		## 引数 `-- landscape` / `-- portrait` で向きを絞る(省略で両方)。
		## 読み込みが終わらない場面を作る(鳴らさない)。
		## 一覧を開いたときのデッキの数。
		## 一覧が同時に持つ札の上限(見えている段と、その前後)。
		## みんなのデッキの一覧が同時に持つ尾根の上限。
		## `SandAudit` より先に部品を読む(`SandAudit` から読み始めると、終了のときに Godot が落ちる)。
		# 持っていないカードの入ったデッキ。
		## 持っているカードで組んだ30枚。`skip` で中身をずらす。
		# 並びが滑り終わってから測る。
		## 札を押す → 1枚入る → 砂の器を押す → 戻る。
		## 紹介1件。コメントは `length` 字。`breaks` のときは文ごとに改行する。
		# 前から30枚は、持っていないカードを含む。
		## デッキ一覧・デッキ編集・みんなのデッキの合格基準(機械で測れるもの。`SandAudit`)を、中身の違う場面ごとに縦横で確かめる。
		## あわせて、札を押すと1枚入り、砂の器を押すと1枚戻ることと、一覧が見えているものしか作らないこと、
		## 紹介を押すとその1件が開き、「デッキに追加」で自分のデッキが1つ増えることを見る。
		## 引数 `-- landscape` / `-- portrait` で向きを絞る(省略で両方)。
		## 読み込みが終わらない場面を作る(鳴らさない)。
		## 一覧を開いたときのデッキの数。
		## 一覧が同時に持つ札の上限(見えている段と、その前後)。
		## みんなのデッキの一覧が同時に持つ尾根の上限。
		## `SandAudit` より先に部品を読む(`SandAudit` から読み始めると、終了のときに Godot が落ちる)。
		# 持っていないカードの入ったデッキ。
		## 持っているカードで組んだ30枚。`skip` で中身をずらす。
		# 並びが滑り終わってから測る。
		## 札を押す → 1枚入る → 砂の器を押す → 戻る。
		## 紹介1件。コメントは `length` 字。`breaks` のときは文ごとに改行する。
		# 前から30枚は、持っていないカードを含む。
		## デッキ一覧・デッキ編集・みんなのデッキの合格基準(機械で測れるもの。`SandAudit`)を、中身の違う場面ごとに縦横で確かめる。
		## あわせて、札を押すと1枚入り、砂の器を押すと1枚戻ることと、一覧が見えているものしか作らないこと、
		## 紹介を押すとその1件が開き、「デッキに追加」で自分のデッキが1つ増えることを見る。
		## 引数 `-- landscape` / `-- portrait` で向きを絞る(省略で両方)。
		## 読み込みが終わらない場面を作る(鳴らさない)。
		## 一覧を開いたときのデッキの数。
		## 一覧が同時に持つ札の上限(見えている段と、その前後)。
		## みんなのデッキの一覧が同時に持つ尾根の上限。
		## `SandAudit` より先に部品を読む(`SandAudit` から読み始めると、終了のときに Godot が落ちる)。
		# 持っていないカードの入ったデッキ。
		## 持っているカードで組んだ30枚。`skip` で中身をずらす。
		# 並びが滑り終わってから測る。
		## 札を押す → 1枚入る → 砂の器を押す → 戻る。
		## 紹介1件。コメントは `length` 字。`breaks` のときは文ごとに改行する。
		# 前から30枚は、持っていないカードを含む。
		## デッキ一覧・デッキ編集・みんなのデッキの合格基準(機械で測れるもの。`SandAudit`)を、中身の違う場面ごとに縦横で確かめる。
		## あわせて、札を押すと1枚入り、砂の器を押すと1枚戻ることと、一覧が見えているものしか作らないこと、
		## 紹介を押すとその1件が開き、「デッキに追加」で自分のデッキが1つ増えることを見る。
		## 引数 `-- landscape` / `-- portrait` で向きを絞る(省略で両方)。
		## 読み込みが終わらない場面を作る(鳴らさない)。
		## 一覧を開いたときのデッキの数。
		## 一覧が同時に持つ札の上限(見えている段と、その前後)。
		## みんなのデッキの一覧が同時に持つ尾根の上限。
		## `SandAudit` より先に部品を読む(`SandAudit` から読み始めると、終了のときに Godot が落ちる)。
		# 持っていないカードの入ったデッキ。
		## 持っているカードで組んだ30枚。`skip` で中身をずらす。
		# 並びが滑り終わってから測る。
		## 札を押す → 1枚入る → 砂の器を押す → 戻る。
		## 紹介1件。コメントは `length` 字。`breaks` のときは文ごとに改行する。
		# 前から30枚は、持っていないカードを含む。
		## デッキ一覧・デッキ編集・みんなのデッキの合格基準(機械で測れるもの。`SandAudit`)を、中身の違う場面ごとに縦横で確かめる。
		## あわせて、札を押すと1枚入り、砂の器を押すと1枚戻ることと、一覧が見えているものしか作らないこと、
		## 紹介を押すとその1件が開き、「デッキに追加」で自分のデッキが1つ増えることを見る。
		## 引数 `-- landscape` / `-- portrait` で向きを絞る(省略で両方)。
		## 読み込みが終わらない場面を作る(鳴らさない)。
		## 一覧を開いたときのデッキの数。
		## 一覧が同時に持つ札の上限(見えている段と、その前後)。
		## みんなのデッキの一覧が同時に持つ尾根の上限。
		## `SandAudit` より先に部品を読む(`SandAudit` から読み始めると、終了のときに Godot が落ちる)。
		# 持っていないカードの入ったデッキ。
		## 持っているカードで組んだ30枚。`skip` で中身をずらす。
		# 並びが滑り終わってから測る。
		## 札を押す → 1枚入る → 砂の器を押す → 戻る。
		## 紹介1件。コメントは `length` 字。`breaks` のときは文ごとに改行する。
		# 前から30枚は、持っていないカードを含む。
		## デッキ一覧・デッキ編集・みんなのデッキの合格基準(機械で測れるもの。`SandAudit`)を、中身の違う場面ごとに縦横で確かめる。
		## あわせて、札を押すと1枚入り、砂の器を押すと1枚戻ることと、一覧が見えているものしか作らないこと、
		## 紹介を押すとその1件が開き、「デッキに追加」で自分のデッキが1つ増えることを見る。
		## 引数 `-- landscape` / `-- portrait` で向きを絞る(省略で両方)。
		## 読み込みが終わらない場面を作る(鳴らさない)。
		## 一覧を開いたときのデッキの数。
		## 一覧が同時に持つ札の上限(見えている段と、その前後)。
		## みんなのデッキの一覧が同時に持つ尾根の上限。
		## `SandAudit` より先に部品を読む(`SandAudit` から読み始めると、終了のときに Godot が落ちる)。
		# 持っていないカードの入ったデッキ。
		## 持っているカードで組んだ30枚。`skip` で中身をずらす。
		# 並びが滑り終わってから測る。
		## 札を押す → 1枚入る → 砂の器を押す → 戻る。
		## 紹介1件。コメントは `length` 字。`breaks` のときは文ごとに改行する。
		# 前から30枚は、持っていないカードを含む。
		## デッキ一覧・デッキ編集・みんなのデッキの合格基準(機械で測れるもの。`SandAudit`)を、中身の違う場面ごとに縦横で確かめる。
		## あわせて、札を押すと1枚入り、砂の器を押すと1枚戻ることと、一覧が見えているものしか作らないこと、
		## 紹介を押すとその1件が開き、「デッキに追加」で自分のデッキが1つ増えることを見る。
		## 引数 `-- landscape` / `-- portrait` で向きを絞る(省略で両方)。
		## 読み込みが終わらない場面を作る(鳴らさない)。
		## 一覧を開いたときのデッキの数。
		## 一覧が同時に持つ札の上限(見えている段と、その前後)。
		## みんなのデッキの一覧が同時に持つ尾根の上限。
		## `SandAudit` より先に部品を読む(`SandAudit` から読み始めると、終了のときに Godot が落ちる)。
		# 持っていないカードの入ったデッキ。
		## 持っているカードで組んだ30枚。`skip` で中身をずらす。
		# 並びが滑り終わってから測る。
		## 札を押す → 1枚入る → 砂の器を押す → 戻る。
		## 紹介1件。コメントは `length` 字。`breaks` のときは文ごとに改行する。
		# 前から30枚は、持っていないカードを含む。
		func() -> Variant:
## デッキ一覧・デッキ編集・みんなのデッキの合格基準(機械で測れるもの。`SandAudit`)を、中身の違う場面ごとに縦横で確かめる。
## あわせて、札を押すと1枚入り、砂の器を押すと1枚戻ることと、一覧が見えているものしか作らないこと、
## 紹介を押すとその1件が開き、「デッキに追加」で自分のデッキが1つ増えることを見る。
## 引数 `-- landscape` / `-- portrait` で向きを絞る(省略で両方)。

## 読み込みが終わらない場面を作る(鳴らさない)。

## 一覧を開いたときのデッキの数。

## 一覧が同時に持つ札の上限(見えている段と、その前後)。

## みんなのデッキの一覧が同時に持つ尾根の上限。

## `SandAudit` より先に部品を読む(`SandAudit` から読み始めると、終了のときに Godot が落ちる)。

			# 持っていないカードの入ったデッキ。

## 持っているカードで組んだ30枚。`skip` で中身をずらす。

			# 並びが滑り終わってから測る。

## 札を押す → 1枚入る → 砂の器を押す → 戻る。

## 紹介1件。コメントは `length` 字。`breaks` のときは文ごとに改行する。

			# 前から30枚は、持っていないカードを含む。

			## デッキ一覧・デッキ編集・みんなのデッキの合格基準(機械で測れるもの。`SandAudit`)を、中身の違う場面ごとに縦横で確かめる。
			## あわせて、札を押すと1枚入り、砂の器を押すと1枚戻ることと、一覧が見えているものしか作らないこと、
			## 紹介を押すとその1件が開き、「デッキに追加」で自分のデッキが1つ増えることを見る。
			## 引数 `-- landscape` / `-- portrait` で向きを絞る(省略で両方)。
			## 読み込みが終わらない場面を作る(鳴らさない)。
			## 一覧を開いたときのデッキの数。
			## 一覧が同時に持つ札の上限(見えている段と、その前後)。
			## みんなのデッキの一覧が同時に持つ尾根の上限。
			## `SandAudit` より先に部品を読む(`SandAudit` から読み始めると、終了のときに Godot が落ちる)。
			# 持っていないカードの入ったデッキ。
			## 持っているカードで組んだ30枚。`skip` で中身をずらす。
			# 並びが滑り終わってから測る。
			## 札を押す → 1枚入る → 砂の器を押す → 戻る。
			## 紹介1件。コメントは `length` 字。`breaks` のときは文ごとに改行する。
			# 前から30枚は、持っていないカードを含む。
			## デッキ一覧・デッキ編集・みんなのデッキの合格基準(機械で測れるもの。`SandAudit`)を、中身の違う場面ごとに縦横で確かめる。
			## あわせて、札を押すと1枚入り、砂の器を押すと1枚戻ることと、一覧が見えているものしか作らないこと、
			## 紹介を押すとその1件が開き、「デッキに追加」で自分のデッキが1つ増えることを見る。
			## 引数 `-- landscape` / `-- portrait` で向きを絞る(省略で両方)。
			## 読み込みが終わらない場面を作る(鳴らさない)。
			## 一覧を開いたときのデッキの数。
			## 一覧が同時に持つ札の上限(見えている段と、その前後)。
			## みんなのデッキの一覧が同時に持つ尾根の上限。
			## `SandAudit` より先に部品を読む(`SandAudit` から読み始めると、終了のときに Godot が落ちる)。
			# 持っていないカードの入ったデッキ。
			## 持っているカードで組んだ30枚。`skip` で中身をずらす。
			# 並びが滑り終わってから測る。
			## 札を押す → 1枚入る → 砂の器を押す → 戻る。
			## 紹介1件。コメントは `length` 字。`breaks` のときは文ごとに改行する。
			# 前から30枚は、持っていないカードを含む。
			## デッキ一覧・デッキ編集・みんなのデッキの合格基準(機械で測れるもの。`SandAudit`)を、中身の違う場面ごとに縦横で確かめる。
			## あわせて、札を押すと1枚入り、砂の器を押すと1枚戻ることと、一覧が見えているものしか作らないこと、
			## 紹介を押すとその1件が開き、「デッキに追加」で自分のデッキが1つ増えることを見る。
			## 引数 `-- landscape` / `-- portrait` で向きを絞る(省略で両方)。
			## 読み込みが終わらない場面を作る(鳴らさない)。
			## 一覧を開いたときのデッキの数。
			## 一覧が同時に持つ札の上限(見えている段と、その前後)。
			## みんなのデッキの一覧が同時に持つ尾根の上限。
			## `SandAudit` より先に部品を読む(`SandAudit` から読み始めると、終了のときに Godot が落ちる)。
			# 持っていないカードの入ったデッキ。
			## 持っているカードで組んだ30枚。`skip` で中身をずらす。
			# 並びが滑り終わってから測る。
			## 札を押す → 1枚入る → 砂の器を押す → 戻る。
			## 紹介1件。コメントは `length` 字。`breaks` のときは文ごとに改行する。
			# 前から30枚は、持っていないカードを含む。
			## デッキ一覧・デッキ編集・みんなのデッキの合格基準(機械で測れるもの。`SandAudit`)を、中身の違う場面ごとに縦横で確かめる。
			## あわせて、札を押すと1枚入り、砂の器を押すと1枚戻ることと、一覧が見えているものしか作らないこと、
			## 紹介を押すとその1件が開き、「デッキに追加」で自分のデッキが1つ増えることを見る。
			## 引数 `-- landscape` / `-- portrait` で向きを絞る(省略で両方)。
			## 読み込みが終わらない場面を作る(鳴らさない)。
			## 一覧を開いたときのデッキの数。
			## 一覧が同時に持つ札の上限(見えている段と、その前後)。
			## みんなのデッキの一覧が同時に持つ尾根の上限。
			## `SandAudit` より先に部品を読む(`SandAudit` から読み始めると、終了のときに Godot が落ちる)。
			# 持っていないカードの入ったデッキ。
			## 持っているカードで組んだ30枚。`skip` で中身をずらす。
			# 並びが滑り終わってから測る。
			## 札を押す → 1枚入る → 砂の器を押す → 戻る。
			## 紹介1件。コメントは `length` 字。`breaks` のときは文ごとに改行する。
			# 前から30枚は、持っていないカードを含む。
			## デッキ一覧・デッキ編集・みんなのデッキの合格基準(機械で測れるもの。`SandAudit`)を、中身の違う場面ごとに縦横で確かめる。
			## あわせて、札を押すと1枚入り、砂の器を押すと1枚戻ることと、一覧が見えているものしか作らないこと、
			## 紹介を押すとその1件が開き、「デッキに追加」で自分のデッキが1つ増えることを見る。
			## 引数 `-- landscape` / `-- portrait` で向きを絞る(省略で両方)。
			## 読み込みが終わらない場面を作る(鳴らさない)。
			## 一覧を開いたときのデッキの数。
			## 一覧が同時に持つ札の上限(見えている段と、その前後)。
			## みんなのデッキの一覧が同時に持つ尾根の上限。
			## `SandAudit` より先に部品を読む(`SandAudit` から読み始めると、終了のときに Godot が落ちる)。
			# 持っていないカードの入ったデッキ。
			## 持っているカードで組んだ30枚。`skip` で中身をずらす。
			# 並びが滑り終わってから測る。
			## 札を押す → 1枚入る → 砂の器を押す → 戻る。
			## 紹介1件。コメントは `length` 字。`breaks` のときは文ごとに改行する。
			# 前から30枚は、持っていないカードを含む。
			## デッキ一覧・デッキ編集・みんなのデッキの合格基準(機械で測れるもの。`SandAudit`)を、中身の違う場面ごとに縦横で確かめる。
			## あわせて、札を押すと1枚入り、砂の器を押すと1枚戻ることと、一覧が見えているものしか作らないこと、
			## 紹介を押すとその1件が開き、「デッキに追加」で自分のデッキが1つ増えることを見る。
			## 引数 `-- landscape` / `-- portrait` で向きを絞る(省略で両方)。
			## 読み込みが終わらない場面を作る(鳴らさない)。
			## 一覧を開いたときのデッキの数。
			## 一覧が同時に持つ札の上限(見えている段と、その前後)。
			## みんなのデッキの一覧が同時に持つ尾根の上限。
			## `SandAudit` より先に部品を読む(`SandAudit` から読み始めると、終了のときに Godot が落ちる)。
			# 持っていないカードの入ったデッキ。
			## 持っているカードで組んだ30枚。`skip` で中身をずらす。
			# 並びが滑り終わってから測る。
			## 札を押す → 1枚入る → 砂の器を押す → 戻る。
			## 紹介1件。コメントは `length` 字。`breaks` のときは文ごとに改行する。
			# 前から30枚は、持っていないカードを含む。
			## デッキ一覧・デッキ編集・みんなのデッキの合格基準(機械で測れるもの。`SandAudit`)を、中身の違う場面ごとに縦横で確かめる。
			## あわせて、札を押すと1枚入り、砂の器を押すと1枚戻ることと、一覧が見えているものしか作らないこと、
			## 紹介を押すとその1件が開き、「デッキに追加」で自分のデッキが1つ増えることを見る。
			## 引数 `-- landscape` / `-- portrait` で向きを絞る(省略で両方)。
			## 読み込みが終わらない場面を作る(鳴らさない)。
			## 一覧を開いたときのデッキの数。
			## 一覧が同時に持つ札の上限(見えている段と、その前後)。
			## みんなのデッキの一覧が同時に持つ尾根の上限。
			## `SandAudit` より先に部品を読む(`SandAudit` から読み始めると、終了のときに Godot が落ちる)。
			# 持っていないカードの入ったデッキ。
			## 持っているカードで組んだ30枚。`skip` で中身をずらす。
			# 並びが滑り終わってから測る。
			## 札を押す → 1枚入る → 砂の器を押す → 戻る。
			## 紹介1件。コメントは `length` 字。`breaks` のときは文ごとに改行する。
			# 前から30枚は、持っていないカードを含む。

## デッキ一覧・デッキ編集・みんなのデッキの合格基準(機械で測れるもの。`SandAudit`)を、中身の違う場面ごとに縦横で確かめる。
## あわせて、札を押すと1枚入り、砂の器を押すと1枚戻ることと、一覧が見えているものしか作らないこと、
## 紹介を押すとその1件が開き、「デッキに追加」で自分のデッキが1つ増えることを見る。
## 引数 `-- landscape` / `-- portrait` で向きを絞る(省略で両方)。

## 読み込みが終わらない場面を作る(鳴らさない)。

## 一覧を開いたときのデッキの数。

## 一覧が同時に持つ札の上限(見えている段と、その前後)。

## みんなのデッキの一覧が同時に持つ尾根の上限。

## `SandAudit` より先に部品を読む(`SandAudit` から読み始めると、終了のときに Godot が落ちる)。

			# 持っていないカードの入ったデッキ。

## 持っているカードで組んだ30枚。`skip` で中身をずらす。

			# 並びが滑り終わってから測る。

## 札を押す → 1枚入る → 砂の器を押す → 戻る。

## 紹介1件。コメントは `length` 字。`breaks` のときは文ごとに改行する。

			# 前から30枚は、持っていないカードを含む。

			## デッキ一覧・デッキ編集・みんなのデッキの合格基準(機械で測れるもの。`SandAudit`)を、中身の違う場面ごとに縦横で確かめる。
			## あわせて、札を押すと1枚入り、砂の器を押すと1枚戻ることと、一覧が見えているものしか作らないこと、
			## 紹介を押すとその1件が開き、「デッキに追加」で自分のデッキが1つ増えることを見る。
			## 引数 `-- landscape` / `-- portrait` で向きを絞る(省略で両方)。
			## 読み込みが終わらない場面を作る(鳴らさない)。
			## 一覧を開いたときのデッキの数。
			## 一覧が同時に持つ札の上限(見えている段と、その前後)。
			## みんなのデッキの一覧が同時に持つ尾根の上限。
			## `SandAudit` より先に部品を読む(`SandAudit` から読み始めると、終了のときに Godot が落ちる)。
			# 持っていないカードの入ったデッキ。
			## 持っているカードで組んだ30枚。`skip` で中身をずらす。
			# 並びが滑り終わってから測る。
			## 札を押す → 1枚入る → 砂の器を押す → 戻る。
			## 紹介1件。コメントは `length` 字。`breaks` のときは文ごとに改行する。
			# 前から30枚は、持っていないカードを含む。
			## デッキ一覧・デッキ編集・みんなのデッキの合格基準(機械で測れるもの。`SandAudit`)を、中身の違う場面ごとに縦横で確かめる。
			## あわせて、札を押すと1枚入り、砂の器を押すと1枚戻ることと、一覧が見えているものしか作らないこと、
			## 紹介を押すとその1件が開き、「デッキに追加」で自分のデッキが1つ増えることを見る。
			## 引数 `-- landscape` / `-- portrait` で向きを絞る(省略で両方)。
			## 読み込みが終わらない場面を作る(鳴らさない)。
			## 一覧を開いたときのデッキの数。
			## 一覧が同時に持つ札の上限(見えている段と、その前後)。
			## みんなのデッキの一覧が同時に持つ尾根の上限。
			## `SandAudit` より先に部品を読む(`SandAudit` から読み始めると、終了のときに Godot が落ちる)。
			# 持っていないカードの入ったデッキ。
			## 持っているカードで組んだ30枚。`skip` で中身をずらす。
			# 並びが滑り終わってから測る。
			## 札を押す → 1枚入る → 砂の器を押す → 戻る。
			## 紹介1件。コメントは `length` 字。`breaks` のときは文ごとに改行する。
			# 前から30枚は、持っていないカードを含む。
			## デッキ一覧・デッキ編集・みんなのデッキの合格基準(機械で測れるもの。`SandAudit`)を、中身の違う場面ごとに縦横で確かめる。
			## あわせて、札を押すと1枚入り、砂の器を押すと1枚戻ることと、一覧が見えているものしか作らないこと、
			## 紹介を押すとその1件が開き、「デッキに追加」で自分のデッキが1つ増えることを見る。
			## 引数 `-- landscape` / `-- portrait` で向きを絞る(省略で両方)。
			## 読み込みが終わらない場面を作る(鳴らさない)。
			## 一覧を開いたときのデッキの数。
			## 一覧が同時に持つ札の上限(見えている段と、その前後)。
			## みんなのデッキの一覧が同時に持つ尾根の上限。
			## `SandAudit` より先に部品を読む(`SandAudit` から読み始めると、終了のときに Godot が落ちる)。
			# 持っていないカードの入ったデッキ。
			## 持っているカードで組んだ30枚。`skip` で中身をずらす。
			# 並びが滑り終わってから測る。
			## 札を押す → 1枚入る → 砂の器を押す → 戻る。
			## 紹介1件。コメントは `length` 字。`breaks` のときは文ごとに改行する。
			# 前から30枚は、持っていないカードを含む。

## デッキ一覧・デッキ編集・みんなのデッキの合格基準(機械で測れるもの。`SandAudit`)を、中身の違う場面ごとに縦横で確かめる。
## あわせて、札を押すと1枚入り、砂の器を押すと1枚戻ることと、一覧が見えているものしか作らないこと、
## 紹介を押すとその1件が開き、「デッキに追加」で自分のデッキが1つ増えることを見る。
## 引数 `-- landscape` / `-- portrait` で向きを絞る(省略で両方)。

## 読み込みが終わらない場面を作る(鳴らさない)。

## 一覧を開いたときのデッキの数。

## 一覧が同時に持つ札の上限(見えている段と、その前後)。

## みんなのデッキの一覧が同時に持つ尾根の上限。

## `SandAudit` より先に部品を読む(`SandAudit` から読み始めると、終了のときに Godot が落ちる)。

			# 持っていないカードの入ったデッキ。

## 持っているカードで組んだ30枚。`skip` で中身をずらす。

			# 並びが滑り終わってから測る。

## 札を押す → 1枚入る → 砂の器を押す → 戻る。

## 紹介1件。コメントは `length` 字。`breaks` のときは文ごとに改行する。

			# 前から30枚は、持っていないカードを含む。

			## デッキ一覧・デッキ編集・みんなのデッキの合格基準(機械で測れるもの。`SandAudit`)を、中身の違う場面ごとに縦横で確かめる。
			## あわせて、札を押すと1枚入り、砂の器を押すと1枚戻ることと、一覧が見えているものしか作らないこと、
			## 紹介を押すとその1件が開き、「デッキに追加」で自分のデッキが1つ増えることを見る。
			## 引数 `-- landscape` / `-- portrait` で向きを絞る(省略で両方)。
			## 読み込みが終わらない場面を作る(鳴らさない)。
			## 一覧を開いたときのデッキの数。
			## 一覧が同時に持つ札の上限(見えている段と、その前後)。
			## みんなのデッキの一覧が同時に持つ尾根の上限。
			## `SandAudit` より先に部品を読む(`SandAudit` から読み始めると、終了のときに Godot が落ちる)。
			# 持っていないカードの入ったデッキ。
			## 持っているカードで組んだ30枚。`skip` で中身をずらす。
			# 並びが滑り終わってから測る。
			## 札を押す → 1枚入る → 砂の器を押す → 戻る。
			## 紹介1件。コメントは `length` 字。`breaks` のときは文ごとに改行する。
			# 前から30枚は、持っていないカードを含む。

## デッキ一覧・デッキ編集・みんなのデッキの合格基準(機械で測れるもの。`SandAudit`)を、中身の違う場面ごとに縦横で確かめる。
## あわせて、札を押すと1枚入り、砂の器を押すと1枚戻ることと、一覧が見えているものしか作らないこと、
## 紹介を押すとその1件が開き、「デッキに追加」で自分のデッキが1つ増えることを見る。
## 引数 `-- landscape` / `-- portrait` で向きを絞る(省略で両方)。

## 読み込みが終わらない場面を作る(鳴らさない)。

## 一覧を開いたときのデッキの数。

## 一覧が同時に持つ札の上限(見えている段と、その前後)。

## みんなのデッキの一覧が同時に持つ尾根の上限。

## `SandAudit` より先に部品を読む(`SandAudit` から読み始めると、終了のときに Godot が落ちる)。

			# 持っていないカードの入ったデッキ。

## 持っているカードで組んだ30枚。`skip` で中身をずらす。

			# 並びが滑り終わってから測る。

## 札を押す → 1枚入る → 砂の器を押す → 戻る。

## 紹介1件。コメントは `length` 字。`breaks` のときは文ごとに改行する。

			# 前から30枚は、持っていないカードを含む。

## デッキ一覧・デッキ編集・みんなのデッキの合格基準(機械で測れるもの。`SandAudit`)を、中身の違う場面ごとに縦横で確かめる。
## あわせて、札を押すと1枚入り、砂の器を押すと1枚戻ることと、一覧が見えているものしか作らないこと、
## 紹介を押すとその1件が開き、「デッキに追加」で自分のデッキが1つ増えることを見る。
## 引数 `-- landscape` / `-- portrait` で向きを絞る(省略で両方)。

## 読み込みが終わらない場面を作る(鳴らさない)。

## 一覧を開いたときのデッキの数。

## 一覧が同時に持つ札の上限(見えている段と、その前後)。

## みんなのデッキの一覧が同時に持つ尾根の上限。

## `SandAudit` より先に部品を読む(`SandAudit` から読み始めると、終了のときに Godot が落ちる)。

			# 持っていないカードの入ったデッキ。

## 持っているカードで組んだ30枚。`skip` で中身をずらす。

			# 並びが滑り終わってから測る。

## 札を押す → 1枚入る → 砂の器を押す → 戻る。

## 紹介1件。コメントは `length` 字。`breaks` のときは文ごとに改行する。

			# 前から30枚は、持っていないカードを含む。

			await never
			return null,
		"失敗": func() -> Variant: return null,
		"0件": func() -> Variant: return [],
		"1件": func() -> Variant: return many.slice(0, 1),
		"50件": func() -> Variant: return many,
	}
	for name: String in cases:
		var screen := IntroListScreen.new()
		screen.source = cases[name]
		_open(screen)
		screen.open()
		await _measure("みんなのデッキ " + name, screen, IntroListScreen.POSE)
		if name == "50件":
			await _check_ridges(screen, many)
		screen.queue_free()
		await process_frame


## 並べる高さを決める行数(幅だけで求める)が、実際に折った行数と合う。
func _check_excerpt_rows() -> void:
	var look := IntroRidge.Look.portrait() if _side == "portrait" else IntroRidge.Look.landscape()
	for length in range(0, COMMENT_LIMIT + 1, EXCERPT_STEP):
		var comment: String = _intro(length)["comment"]
		var counted := IntroWords.excerpt_rows(comment, look.sub_px, look.comment_room)
		var folded := IntroWords.excerpt(comment, look.sub_px, look.comment_room).size()
		if counted != folded:
			_audit.problems.append("%s: %d字の紹介が%d行に折れる(計算は%d行)" % [_side, length, folded, counted])


func _check_ridges(screen: IntroListScreen, many: Array) -> void:
	var dunes := screen._dunes
	dunes._scroll.scroll_vertical = roundi(dunes._field.custom_minimum_size.y * 0.5)
	await _measure("みんなのデッキ 途中", screen, IntroListScreen.POSE)
	if dunes._ridges.size() > MAX_RIDGES:
		_audit.problems.append("%s: 一覧が尾根を%d本も作る" % [_side, dunes._ridges.size()])
	dunes._scroll.scroll_vertical = roundi(dunes._field.custom_minimum_size.y)
	await _measure("みんなのデッキ 終わり", screen, IntroListScreen.POSE)
	if not dunes._ridges.has(many.size() - 1):
		_audit.problems.append("%s: 終わりまで送っても、最後の紹介が出ない" % _side)
		return
	var opened := []
	screen.picked.connect(opened.append)
	dunes._ridges[many.size() - 1].pressed.emit()
	if opened != [many[-1]]:
		_audit.problems.append("%s: 尾根を押しても、その紹介が開かない" % _side)


func _audit_intro_deck() -> void:
	_write(2)
	var screen := IntroDeckScreen.new()
	_open(screen)
	screen.open(_intro(COMMENT_LIMIT, true))
	await _measure("紹介 改行の多い文", screen, IntroDeckScreen.POSE)
	screen.open(_intro(COMMENT_LIMIT))
	await _measure("紹介 200字", screen, IntroDeckScreen.POSE)
	screen._plank.pressed.emit()
	await create_timer(VesselFlight.SECONDS).timeout
	await _measure("紹介 追加した後", screen, IntroDeckScreen.POSE)
	if CardDeckSave.list_decks().size() != 3 or not screen._plank.disabled or screen._pit != null:
		_audit.problems.append("%s: 「デッキに追加」を押しても、自分のデッキに加わらない" % _side)
	screen.queue_free()
	await process_frame
