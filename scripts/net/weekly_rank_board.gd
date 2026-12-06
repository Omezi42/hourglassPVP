class_name WeeklyRankBoard
extends RefCounted
## 今週のランク勝利数の順位表(GameDesign.md 28章「今週の勝利数」、Architecture.md 10.16節)。
## `weekly_ranked/{week}/entries/{uid}` へ「今週のランクマッチの勝利数」を送り、上位を読む。
## 週の区切りは週替わりの遠征(`WeeklyExpedition`)と同じ。並びは 勝った数 → 先に記録した順(Firestoreのクエリが決める)。

const COLLECTION := "weekly_ranked"
const ENTRIES := "entries"
const LIMIT := 20
## 記録する勝利数の上限(Firestoreのルールの上限と同じ値)。
const MAX_WINS := 999

## 週ごとに読んだ上位の控えと、自分の勝利数。自分が送ったらその週を捨てる。
static var _cache: Dictionary = {}
static var _own_cache: Dictionary = {}


static func entry_path(week: String, uid: String) -> String:
	return "%s/%s/%s/%s" % [COLLECTION, week, ENTRIES, uid]


## ランクマッチで勝ったときに1勝ぶん足す(`RankProgress.apply_result()` の勝利のときだけ呼ぶ)。
## 読めなかったときは足さない(空から書き直して勝利数が戻るのを避ける。Pitfalls.md)。
static func record_win(client: FirestoreClient, uid: String) -> void:
	if client == null or uid.is_empty():
		return
	var week := WeeklyExpedition.current_week()
	var doc: Dictionary = await client.get_document_meta(entry_path(week, uid))
	if not AccountService.read_succeeded(doc):
		return
	var wins := mini(int(doc.get("fields", {}).get("wins", 0)) + 1, MAX_WINS)
	_cache.erase(week)
	_own_cache.erase(week)
	var data := {
		"wins": wins,
		"name": AccountService.display_name(),
		"icon": AccountService.icon_id(),
		"updated_at": int(Time.get_unix_time_from_system()),
	}
	await client.set_document(entry_path(week, uid), data)
	_cache.erase(week)
	_own_cache.erase(week)


## 上位20人 `[{"uid", "name", "icon", "wins"}]`。読めなかったときは null(0人とは分ける)。
static func load_top(week: String) -> Variant:
	if _cache.has(week):
		return _cache[week]
	var client := NetSession.client
	if client == null:
		return null
	var docs: Variant = await client.query_weekly_wins_board(COLLECTION, week, LIMIT)
	if not (docs is Array):
		return null
	var rows: Array[Dictionary] = []
	for doc: Dictionary in docs:
		var fields: Dictionary = doc.get("fields", {})
		(
			rows
			. append(
				{
					"uid": str(doc.get("id", "")),
					"name": str(fields.get("name", "")),
					"icon": str(fields.get("icon", UserProfileLibrary.DEFAULT_ICON_ID)),
					"wins": int(fields.get("wins", 0)),
				}
			)
		)
	_cache[week] = rows
	return rows


## 自分の今週の勝利数。まだ1勝もしていない・読めなかったときは -1(最下段の自分の行を出さない)。
static func load_own(week: String, uid: String) -> int:
	if uid.is_empty():
		return -1
	if _own_cache.has(week):
		return _own_cache[week]
	var client := NetSession.client
	if client == null:
		return -1
	var doc: Dictionary = await client.get_document_meta(entry_path(week, uid))
	if not bool(doc.get("exists", false)):
		return -1
	var wins := int(doc.get("fields", {}).get("wins", 0))
	_own_cache[week] = wins
	return wins


## 撮影・検査用。通信せずに順位表の中身を与える。
static func set_cache_for_test(week: String, rows: Array, own_wins: int) -> void:
	_cache[week] = rows
	_own_cache[week] = own_wins


static func clear_cache() -> void:
	_cache.clear()
	_own_cache.clear()
