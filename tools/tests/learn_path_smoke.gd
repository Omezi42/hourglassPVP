extends SceneTree
## 遊び方・画面の見かた・辞書・図鑑の行き来(GameDesign.md 16章)。「戻る」が開いていたページへ1つずつ戻り、
## 2つの画面を往復しても堂々めぐりにならずホームへ帰るか。`Main` を丸ごと起こすため `tools/check.sh` から起動する。

const TEST_SAVE_PATH := "user://test_learn_path_ui_state.json"
const PAGE := 3
const WORD := 2

var _main: Node
var _problems: Array[String] = []


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	UiState._save_path = TEST_SAVE_PATH
	_main = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(_main)
	await process_frame
	_main._show_only(_main.home_screen)
	await _round_trip()
	await _down_to_a_card()
	for line in _problems:
		print(line)
	print("learn path passed" if _problems.is_empty() else "learn path FAILED")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_SAVE_PATH))
	quit()


func _at(screen: Control, what: String) -> void:
	await process_frame
	if _main._active_screen != screen:
		_problems.append(
			"%s: いまの画面は %s" % [what, _main._active_screen.get_script().get_global_name()]
		)


## 遊び方 → 画面の見かた → 遊び方 と渡ってから「戻る」。
func _round_trip() -> void:
	_main.home_screen.rules_requested.emit()
	var rules: RuleScreen = _main.rule_screen
	await _at(rules, "ホームから遊び方")
	rules.go_to(PAGE)
	rules.guide_requested.emit()
	await _at(_main.screen_guide_screen, "遊び方から画面の見かた")
	_main.screen_guide_screen.rules_requested.emit()
	await _at(rules, "画面の見かたから遊び方")
	if rules.page != PAGE:
		_problems.append("開いていたページへ戻らない")
	rules.back_pressed.emit()
	await _at(_main.home_screen, "往復したあとの戻る")


## 遊び方 → 辞書 → 図鑑 と渡り、1つずつ戻る。
func _down_to_a_card() -> void:
	_main.home_screen.rules_requested.emit()
	var rules: RuleScreen = _main.rule_screen
	if rules.page != 0:
		_problems.append("ホームから開き直しても先頭から始まらない")
	rules.go_to(PAGE)
	rules.words_requested.emit()
	var words: KeywordDictScreen = _main.keyword_dict_screen
	await _at(words, "遊び方から辞書")
	words.show_entry(WORD)
	var card := KeywordEntries.cards_with(KeywordEntries.all_entries()[WORD])[0]
	words.card_requested.emit(card)
	await _at(_main.card_list_screen, "辞書から図鑑")
	_main.card_list_screen.back_pressed.emit()
	await _at(words, "図鑑から戻る")
	if words._now != WORD:
		_problems.append("開いていた語へ戻らない")
	words.back_pressed.emit()
	await _at(rules, "辞書から戻る")
	if rules.page != PAGE:
		_problems.append("辞書から戻ると、開いていたページでない")
	rules.back_pressed.emit()
	await _at(_main.home_screen, "遊び方から戻る")
