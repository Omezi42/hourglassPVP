class_name WeeklyBossBoard
extends RefCounted
## 今週の主の順位表(GameDesign.md 27章「今週の主」、Architecture.md 10.15節)。
## `weekly_boss/{week}/entries/{uid}` へ自分の手番の数と残りHPを送り、上位を読む。
## 並びは 競う数字を詰めた `score` → 先に記録した順(Firestoreのクエリが決める)。

const COLLECTION := "weekly_boss"
const ENTRIES := "entries"
const LIMIT := 20

## 週ごとに読んだ上位の控え。自分が送ったらその週を捨てる。
static var _cache: Dictionary = {}


static func entry_path(week: String, uid: String) -> String:
	return "%s/%s/%s/%s" % [COLLECTION, week, ENTRIES, uid]


## 自分の記録を送る。サインインしていないときは何もしない。**await しない呼び出しを前提にしてある**
## (結果の表示を通信で止めないため)。
static func submit(uid: String, week: String, turns: int, hp: int) -> void:
	if uid.is_empty() or week.is_empty():
		return
	var client := NetSession.client
	if client == null or client.auth == null or client.auth.uid != uid:
		return
	_cache.erase(week)
	await client.set_document(entry_path(week, uid), entry_of(week, turns, hp))
	# 書き終える前に読まれた控えは、書く前の順位のままかもしれない。
	_cache.erase(week)


static func entry_of(week: String, turns: int, hp: int) -> Dictionary:
	return {
		"turns": turns,
		"hp": hp,
		"score": WeeklyBoss.score_of(WeeklyBoss.boss_of(week), turns, hp),
		"name": AccountService.display_name(),
		"icon": AccountService.icon_id(),
		"updated_at": int(Time.get_unix_time_from_system()),
	}


## 上位20人 `[{"uid", "name", "icon", "turns", "hp"}]`。読めなかったときは null(0人とは分ける)。
static func load_top(week: String) -> Variant:
	if _cache.has(week):
		return _cache[week]
	var client := NetSession.client
	if client == null:
		return null
	var docs: Variant = await client.query_weekly_entries(COLLECTION, week, "score", LIMIT)
	if not (docs is Array):
		return null
	var rows: Array[Dictionary] = []
	for doc: Dictionary in docs:
		var fields: Dictionary = doc.get("fields", {})
		var row := {
			"uid": str(doc.get("id", "")),
			"name": str(fields.get("name", "")),
			"icon": str(fields.get("icon", UserProfileLibrary.DEFAULT_ICON_ID)),
			"turns": int(fields.get("turns", 0)),
			"hp": int(fields.get("hp", 0)),
		}
		rows.append(row)
	_cache[week] = rows
	return rows


## 読み込み済みの上位のうち自分の順位。読んでいない・入っていなければ0。
static func cached_rank(week: String, uid: String) -> int:
	return rank_in(_cache.get(week, []), uid)


## 上位の一覧の中の自分の順位(1始まり)。入っていなければ0。
static func rank_in(rows: Array, uid: String) -> int:
	if uid.is_empty():
		return 0
	for i in rows.size():
		if str((rows[i] as Dictionary).get("uid", "")) == uid:
			return i + 1
	return 0


static func has_cache(week: String) -> bool:
	return _cache.has(week)


## 撮影・検査用。通信せずに順位表の中身を与える。
static func set_cache_for_test(week: String, rows: Array) -> void:
	_cache[week] = rows


static func clear_cache() -> void:
	_cache.clear()
