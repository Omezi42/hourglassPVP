class_name DailyStreak
extends RefCounted
## 今日の1問を連続して解いた日数(GameDesign.md 24章)。
## `PuzzleProgress` と同じ流儀で `user://daily_streak.json` へ**アカウントごとに**貯める。
## **最後に解いた日と、そこまでの連続日数だけを覚える**(連続の途切れは日付の比べで分かるため、解いた日の一覧は持たない)。
## アカウントへは送らない(端末ごとの記録)。

const SAVE_PATH := "user://daily_streak.json"
## 連続として見せる最小の日数。0日・1日は札へ出さない(控えめに見せるため)。
const SHOW_FROM := 2
const NOTE_FORMAT := "%d日連続"

static var _loaded := false
static var _muted := false
static var _data: Dictionary = {}


## 今日(`today_key`)の問題を解いたことを記録する。同じ日の2度目は何もしない。
static func record(owner_uid: String, today_key: String) -> void:
	var entry := _entry(owner_uid)
	var last := str(entry.get("last", ""))
	if last == today_key:
		return
	var run := int(entry.get("run", 0))
	entry["run"] = run + 1 if last == _previous_key(today_key) else 1
	entry["last"] = today_key
	_save()


## いま続いている連続日数。今日解いていなくても、昨日まで続いていれば昨日までの日数(今日解けばさらに伸びる)。
static func current(owner_uid: String, today_key: String) -> int:
	var entry := _entry(owner_uid)
	var last := str(entry.get("last", ""))
	if last == today_key or last == _previous_key(today_key):
		return int(entry.get("run", 0))
	return 0


## 札へ添える「N日連続」。`SHOW_FROM` 日に満たなければ空。
static func note(owner_uid: String, today_key: String) -> String:
	var days := current(owner_uid, today_key)
	return NOTE_FORMAT % days if days >= SHOW_FROM else ""


static func reset_for_test() -> void:
	_muted = true
	_loaded = true
	_data = {}


## 前の日の日付("2026-09-28" → "2026-09-27")。
static func _previous_key(key: String) -> String:
	var midnight := int(Time.get_unix_time_from_datetime_string(key + "T00:00:00"))
	return DailyPuzzle.date_key(midnight - DailyPuzzle.JST_OFFSET - DailyPuzzle.DAY_SECONDS)


static func _entry(owner_uid: String) -> Dictionary:
	_ensure_loaded()
	var key := owner_uid if not owner_uid.is_empty() else "local"
	if not _data.has(key):
		_data[key] = {}
	return _data[key]


static func _ensure_loaded() -> void:
	if _loaded:
		return
	_loaded = true
	var file := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if file == null:
		return
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	file.close()
	if parsed is Dictionary:
		_data = parsed


static func _save() -> void:
	if _muted:
		return
	var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file == null:
		return
	file.store_string(JSON.stringify(_data))
	file.close()
