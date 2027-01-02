extends SceneTree
## 対局の入口と出口の行き来(GameDesign.md 9章)。選ぶ画面からデッキ選びを挟まずに対局へ入り、入った画面へ帰るか。
## 結果の「デッキを替える」・ショップ・図鑑・デッキ一覧から次の画面へつながるか。`Main` を丸ごと起こすため
## `tools/check.sh` から起動する。ランクマッチは本物の列へ並んでしまうため、ここでは入らない。

const UI_PATH := "user://test_match_path_ui_state.json"
const DECK_PATH := "user://test_match_path_decks.json"
const FIRST := 0
const SECOND := 1
const SHORT := 2

var _main: Node
var _problems: Array[String] = []


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	UiState._save_path = UI_PATH
	CardDeckSave.save_path = DECK_PATH
	_clear()
	for i in 2:
		CardDeckSave.add_deck("持っている%d" % i, CardPresetDecks.basic())
	CardDeckSave.add_deck("足りない", _cards_not_owned())
	CardDeckSave.set_selected_index(FIRST)
	_main = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(_main)
	await process_frame
	_main._show_only(_main.home_screen)
	await _cpu_and_back(_main.home_screen.battle_requested, "battle_choice")
	await _cpu_and_back(_main.home_screen.solo_requested, "solo_choice")
	await _change_deck_on_sand()
	await _unread_cards()
	AccountService.apply_local_fields({"card_counts": {}})
	await _short_deck()
	await _short_deck_solo()
	await _fight_from_decks()
	await _trial_deck()
	await _without_decks()
	await _shop_ways()
	for line in _problems:
		print(line)
	print("match path passed" if _problems.is_empty() else "match path FAILED")
	_clear()
	quit()


func _clear() -> void:
	for path: String in [UI_PATH, DECK_PATH]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


func _cards_not_owned() -> Array:
	var cards: Array = []
	for card in CardLibrary.sorted_by_cost():
		if AccountService.card_count(card.id) == 0 and cards.size() < MatchState.DECK_SIZE:
			cards.append(card)
	return cards


func _at(screen: Control, what: String) -> void:
	await process_frame
	if _main._active_screen != screen:
		var now: String = _main._active_screen.get_script().get_global_name()
		_problems.append("%s: いまの画面は %s" % [what, now])


func _expect(ok: bool, what: String) -> void:
	if not ok:
		_problems.append(what)


## CPU戦へ入って戻る。続けて「デッキを替える」から、選んだデッキで次の1局へ。
func _cpu_and_back(entrance: Signal, choice_name: String) -> void:
	_main._show_home_back()
	entrance.emit()
	var choice: ChoiceScreen = _main.get(choice_name)
	await _at(choice, "ホームから%s" % choice_name)
	choice.cpu_requested.emit()
	await _at(choice, "CPU戦を押した")
	var picker: CardCpuDifficultyPicker = _main.card_cpu_difficulty_picker
	_expect(picker.visible, "%s: デッキ選びを挟まずに、強さの窓が出ない" % choice_name)
	picker.close()
	picker.picked.emit(CpuMatchSettings.new())
	var stage: Control = _main.card_match_screen
	await _at(stage, "強さを選んだ")
	stage.emit_signal("back_pressed")
	await _at(choice, "CPU戦から戻る")
	picker.picked.emit(CpuMatchSettings.new())
	await _at(stage, "もう1局")
	stage.emit_signal("deck_pressed")
	var decks: CardDeckListScreen = _main.deck_flow.list_screen
	await _at(decks, "結果のデッキを替える")
	decks.deck_picked.emit(SECOND)
	await _at(stage, "選んだデッキで次の1局")
	_expect(CardDeckSave.selected_index() == SECOND, "選んだデッキが使うデッキにならない")
	stage.emit_signal("deck_pressed")
	decks.back_pressed.emit()
	await _at(choice, "デッキを替えるのをやめる")
	CardDeckSave.set_selected_index(FIRST)


func _change_deck_on_sand() -> void:
	var choice: ChoiceScreen = _main.battle_choice
	_main._show_choice(choice)
	choice.deck_change_requested.emit()
	var decks: CardDeckListScreen = _main.deck_flow.list_screen
	await _at(decks, "砂の「替える」")
	decks.deck_picked.emit(SECOND)
	await _at(choice, "替え終えた")
	var shown: String = choice._deck_row._name
	_expect(shown == CardDeckSave.list_decks()[SECOND]["name"], "砂に並ぶデッキが替わらない")


## 所持数をまだ読めていないあいだは、不足とは見なさずに進ませる。
func _unread_cards() -> void:
	AccountService.reset()
	CardDeckSave.set_selected_index(SHORT)
	var choice: ChoiceScreen = _main.battle_choice
	_main._show_choice(choice)
	choice.cpu_requested.emit()
	await _at(choice, "所持数を読む前にCPU戦")
	var picker: CardCpuDifficultyPicker = _main.card_cpu_difficulty_picker
	_expect(picker.visible, "所持数を読む前に、デッキを選び直させる")
	picker.close()


## 持っていないカードの入ったデッキのままなら、始める前に選び直させる。
func _short_deck() -> void:
	CardDeckSave.set_selected_index(SHORT)
	var choice: ChoiceScreen = _main.battle_choice
	_main._show_choice(choice)
	choice.cpu_requested.emit()
	var decks: CardDeckListScreen = _main.deck_flow.list_screen
	await _at(decks, "足りないデッキでCPU戦")
	decks.deck_picked.emit(FIRST)
	await _at(choice, "選び直した")
	var picker: CardCpuDifficultyPicker = _main.card_cpu_difficulty_picker
	_expect(picker.visible, "選び直しても、強さの窓へ進まない")
	picker.close()
	CardDeckSave.set_selected_index(SHORT)
	choice.room_requested.emit()
	await _at(decks, "足りないデッキでルームマッチ")
	decks.deck_picked.emit(FIRST)
	await _at(_main.card_room_screen, "選び直してルームマッチへ")
	_main.card_room_screen.back_pressed.emit()
	await _at(choice, "ルームマッチから戻る")


## 関門と今週の主も同じ。選び直しても、選んであった相手と強さのまま始まるか。
func _short_deck_solo() -> void:
	_main._show_home_back()
	_main.home_screen.solo_requested.emit()
	var gate: GateScreen = _main.solo_flow.gate_screen
	var weekly: WeeklyBossScreen = _main.solo_flow.weekly_screen
	var decks: CardDeckListScreen = _main.deck_flow.list_screen
	for screen: ChallengeScreen in [gate, weekly]:
		CardDeckSave.set_selected_index(SHORT)
		_main.solo_flow.show(screen)
		if screen == gate:
			gate._on_level_picked(SoloChallenge.Level.EXPERT)
		var wanted := screen._challenge()
		screen._plank.go_pressed.emit()
		await _at(decks, "足りないデッキで%s" % screen.name)
		decks.back_pressed.emit()
		await _at(screen, "選び直すのをやめて%s" % screen.name)
		screen._plank.go_pressed.emit()
		decks.deck_picked.emit(FIRST)
		var stage: Control = _main._match_screen()
		await _at(stage, "選び直して%sの1局" % screen.name)
		var started: SoloChallenge = stage.solo._challenge
		if started == null:
			_problems.append("%sの1局が始まらない" % screen.name)
			continue
		var same: bool = started.gate == wanted.gate and started.level == wanted.level
		_expect(same, "%s: 選んであった相手と強さで始まらない" % screen.name)
		_expect(CardDeckSave.within_limit(started.deck), "%s: 足りないデッキで始まる" % screen.name)
		stage.emit_signal("back_pressed")
		await _at(screen, "1局から%sへ戻る" % screen.name)


func _fight_from_decks() -> void:
	_main._show_home_back()
	_main.home_screen.deck_list_requested.emit()
	var decks: CardDeckListScreen = _main.deck_flow.list_screen
	await _at(decks, "ホームからデッキ")
	decks._on_chosen(SHORT)
	_expect(decks._battle_plank.disabled, "足りないデッキで「対局する」が押せる")
	decks._on_chosen(SECOND)
	_expect(not decks._battle_plank.disabled, "使えるデッキで「対局する」が押せない")
	decks._battle_plank.pressed.emit()
	await _at(_main.battle_choice, "デッキの「対局する」")
	_expect(CardDeckSave.selected_index() == SECOND, "「対局する」のデッキが使うデッキにならない")


## お試しデッキを選ぶと、持っていないカードが入っていてもCPU戦へ入れる。ランクマッチだけは選び直させる。
func _trial_deck() -> void:
	var choice: ChoiceScreen = _main.battle_choice
	var decks: CardDeckListScreen = _main.deck_flow.list_screen
	var ready: ReadyDeckScreen = _main.deck_flow.ready_screen
	_main._show_choice(choice)
	choice.deck_change_requested.emit()
	decks.ready_requested.emit()
	await _at(ready, "一覧から用意されたデッキ")
	ready.back_pressed.emit()
	await _at(decks, "用意されたデッキから一覧へ戻る")
	decks.ready_requested.emit()
	var row: Dictionary = CardPresetDecks.TRIALS[0]
	ready.deck_picked.emit(row["id"])
	await _at(choice, "お試しを選んだ")
	_expect(choice._deck_row._name == row["name"], "砂に並ぶデッキがお試しに替わらない")
	choice.cpu_requested.emit()
	var picker: CardCpuDifficultyPicker = _main.card_cpu_difficulty_picker
	_expect(picker.visible, "お試しでCPU戦の強さの窓が出ない")
	picker.close()
	_main.match_flow._ready_for_ranked()
	await _at(decks, "お試しのままランクマッチ")
	decks.ready_requested.emit()
	_expect(ready._groups.size() == 1, "ランクマッチで弾のお試しが選べる")
	ready.back_pressed.emit()
	decks.back_pressed.emit()
	await _at(choice, "ランクマッチのデッキ選びをやめる")
	CardDeckSave.set_selected_index(FIRST)
	_expect(CardDeckSave.selected_ready().is_empty(), "自分のデッキを選んでもお試しのまま")


## 自分のデッキが無い人は「基本」でそのまま始まり、「替える」で用意されたデッキが「基本」を選んで開く。
func _without_decks() -> void:
	var kept := CardDeckSave.list_decks()
	CardDeckSave.save_decks([])
	var choice: ChoiceScreen = _main.battle_choice
	var ready: ReadyDeckScreen = _main.deck_flow.ready_screen
	_main._show_choice(choice)
	_expect(CardDeckSave.can_fight(true), "保存の無い人が「基本」でランクマッチへ入れない")
	choice.deck_change_requested.emit()
	await _at(ready, "保存の無い人の「替える」")
	_expect(ready._row()["id"] == "basic", "「基本」を選んだ状態で開かない")
	ready.back_pressed.emit()
	await _at(choice, "保存の無い人が選ぶのをやめる")
	CardDeckSave.save_decks(kept)
	CardDeckSave.set_selected_index(FIRST)


## ショップは、開いた画面へ帰る。開封の「デッキへ」は一覧へ、編集から来ていれば編集へ。
func _shop_ways() -> void:
	_main._show_home_back()
	_main.home_screen.hourglass_list_requested.emit()
	var almanac: CardListScreen = _main.card_list_screen
	almanac.shop_requested.emit("")
	var shop: CardShopScreen = _main.shop_screen
	await _at(shop, "図鑑からショップ")
	shop.back_pressed.emit()
	await _at(almanac, "ショップから図鑑")
	almanac.back_pressed.emit()
	await _at(_main.home_screen, "図鑑からホーム")
	_main.home_screen.shop_requested.emit()
	shop.decks_requested.emit()
	await _at(_main.deck_flow.list_screen, "開封からデッキ")
	_main.deck_flow.list_screen.back_pressed.emit()
	await _at(_main.home_screen, "デッキからホーム")
	_main.deck_flow.edit(FIRST)
	var editor: CardDeckEditorScreen = _main.deck_flow.editor_screen
	editor.shop_requested.emit("")
	await _at(shop, "編集からショップ")
	shop.decks_requested.emit()
	await _at(editor, "開封から編集")
