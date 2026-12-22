class_name SpotlightMemory
extends RefCounted
## 読めたその日のカードスポットライトの控え(GameDesign.md 9章・26章)。タイトルは通信より前に出るため、
## 端末に控えた1枚が今日のものなら、それを立てる。
##
## タイトルより前に読むスクリプトを増やさないよう、カードの定義(`CardData`)には触れない。

const JST_OFFSET := 9 * 3600
## 正午に次の1枚へ替わる。
const SWITCH_OFFSET := 12 * 3600


## いまのスポットライトの日(JSTの正午で区切る)。この値が変わったときだけ読み直す。
static func day_key(unix_time: int = -1) -> String:
	if unix_time < 0:
		unix_time = int(Time.get_unix_time_from_system())
	var date := Time.get_date_dict_from_unix_time(unix_time + JST_OFFSET - SWITCH_OFFSET)
	return "%04d-%02d-%02d" % [date.year, date.month, date.day]


## 控えた1枚の絵のキー。今日のものでなければ空。
static func recall() -> String:
	var kept := UiState.spotlight()
	return str(kept.get("art_key", "")) if kept.get("day", "") == day_key() else ""


static func keep(day: String, art_key: String) -> void:
	UiState.set_spotlight(day, art_key)
