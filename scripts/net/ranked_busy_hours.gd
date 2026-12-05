class_name RankedBusyHours
extends RefCounted
## ランクマッチの人が多い時間帯(GameDesign.md 11章 / Architecture.md 10.21節)。
## 時間帯を選ぶのは毎朝の `publishWikiStats` だけで、ゲームは起動中に1度読むだけ。

const DOC_PATH := "public_stats/ranked_hours"
const SPAN_HOURS := 2
const HOURS_PER_DAY := 24
const TEXT := "人が多いのは%d〜%d時ごろ"

static var _text := ""
static var _fetched := false


## 読めたら1行を返す。読めない・時間帯が無いときは空。2回目からは読み直さない。
static func fetch(client: FirestoreClient) -> String:
	if _fetched or client == null:
		return _text
	_fetched = true
	var fields: Dictionary = await client.get_document(DOC_PATH)
	_text = text_for(int(fields.get("start_hour", -1)))
	return _text


static func text() -> String:
	return _text


static func text_for(start_hour: int) -> String:
	if start_hour < 0 or start_hour >= HOURS_PER_DAY:
		return ""
	return TEXT % [start_hour, (start_hour + SPAN_HOURS) % HOURS_PER_DAY]
