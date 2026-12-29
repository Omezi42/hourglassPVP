class_name GameWeek
extends RefCounted
## 週の区切り(GameDesign.md 27章・28章)。日本時間の月曜0:00で替わり、週は月曜の日付で呼ぶ。

const JST_OFFSET_SECONDS := 9 * 3600
const SECONDS_PER_DAY := 86400
## 1970-01-01(木曜)から数えた日数 + この値を7で割った余りが0の日が月曜。
const MONDAY_SHIFT := 3
const DAYS_PER_WEEK := 7
const DEADLINE_TEXT := "月曜0:00まで"


## いまの週のid。
static func current() -> String:
	return week_of(Time.get_unix_time_from_system())


## unix秒(UTC)が属する週のid。
static func week_of(unix_seconds: float) -> String:
	var days := floori((unix_seconds + JST_OFFSET_SECONDS) / SECONDS_PER_DAY)
	var monday := days - posmod(days + MONDAY_SHIFT, DAYS_PER_WEEK)
	var t := Time.get_datetime_dict_from_unix_time(monday * SECONDS_PER_DAY)
	return "%04d-%02d-%02d" % [t["year"], t["month"], t["day"]]


## 週の通し番号。
static func number_of(week: String) -> int:
	var days := floori(Time.get_unix_time_from_datetime_string(week) / float(SECONDS_PER_DAY))
	return floori((days + MONDAY_SHIFT) / float(DAYS_PER_WEEK))
