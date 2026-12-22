class_name UiState
extends RefCounted
## 画面まわりの小さな永続状態(Autoloadを使わずstaticで持つ流儀。CardDeckSave と同じ)。
##
## 「ホーム画面を一度でも開いたか」「誘導対局を遊んだか」「デッキ編集の表示(棚/リスト)」を持つ。ホームの印は初回だけ「ルール」タブから
## 始めるための判定に使う(GameDesign.md 9章)。読んだかどうかではなくホームを開いたかで
## 判定しているのは、読了を測るとルールを閉じただけの人へ何度も出てしまうため。

const SAVE_PATH := "user://ui_state.json"
const KEY_HOME_SEEN := "home_seen"
const KEY_TUTORIAL_DONE := "tutorial_done"
const KEY_DECK_AS_LIST := "deck_as_list"
const KEY_FIRST_PLAY_DATE := "first_play_date"
const KEY_SPOTLIGHT := "spotlight"

static var _save_path := SAVE_PATH
static var _loaded := false
static var _state: Dictionary = {}


static func has_seen_home() -> bool:
	_ensure_loaded()
	return bool(_state.get(KEY_HOME_SEEN, false))


static func mark_home_seen() -> void:
	_ensure_loaded()
	if _state.get(KEY_HOME_SEEN, false):
		return
	_state[KEY_HOME_SEEN] = true
	_save()


## 誘導対局を一度でも遊んだか(GameDesign.md 18章)。終えた人へ毎回いちばん目立つ位置で
## 勧め続けないための判定に使う。
static func has_done_tutorial() -> bool:
	_ensure_loaded()
	return bool(_state.get(KEY_TUTORIAL_DONE, false))


static func mark_tutorial_done() -> void:
	_ensure_loaded()
	if _state.get(KEY_TUTORIAL_DONE, false):
		return
	_state[KEY_TUTORIAL_DONE] = true
	_save()


## この端末で初めて遊んだ日(日本時間の `YYYY-MM-DD`。空なら控えが無い)。誘導対局へ入った日を控える
## (GameDesign.md 18章)。以前から遊んでいた端末には控えが無く、「初日」の案内は出ない。
static func first_play_date() -> String:
	_ensure_loaded()
	return str(_state.get(KEY_FIRST_PLAY_DATE, ""))


static func mark_first_play_date(date: String) -> void:
	_ensure_loaded()
	if not str(_state.get(KEY_FIRST_PLAY_DATE, "")).is_empty():
		return
	_state[KEY_FIRST_PLAY_DATE] = date
	_save()


## デッキ編集で編成中のデッキをリストで見せるか(false なら棚。GameDesign.md 9章)。
static func deck_as_list() -> bool:
	_ensure_loaded()
	return bool(_state.get(KEY_DECK_AS_LIST, false))


static func set_deck_as_list(value: bool) -> void:
	_ensure_loaded()
	if bool(_state.get(KEY_DECK_AS_LIST, false)) == value:
		return
	_state[KEY_DECK_AS_LIST] = value
	_save()


## 最後に読めたカードスポットライト(`{"day", "art_key"}`。`SpotlightMemory`)。
static func spotlight() -> Dictionary:
	_ensure_loaded()
	var kept: Variant = _state.get(KEY_SPOTLIGHT, {})
	return kept if kept is Dictionary else {}


static func set_spotlight(day: String, art_key: String) -> void:
	_ensure_loaded()
	var next := {"day": day, "art_key": art_key}
	if spotlight() == next:
		return
	_state[KEY_SPOTLIGHT] = next
	_save()


static func _ensure_loaded() -> void:
	if _loaded:
		return
	_loaded = true
	var file := FileAccess.open(_save_path, FileAccess.READ)
	if file == null:
		return
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	file.close()
	if parsed is Dictionary:
		_state = parsed


static func _save() -> void:
	var file := FileAccess.open(_save_path, FileAccess.WRITE)
	if file == null:
		return
	file.store_string(JSON.stringify(_state))
	file.close()
