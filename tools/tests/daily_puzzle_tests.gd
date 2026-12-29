extends RefCounted
## 今日の1問(GameDesign.md 24章 / Architecture.md 10.12.2節)の検証。
##
## **同梱した各日の問題が、問題集の正解手順で実際に解けることまで確かめる。**
## `.tres` は `schedule.py` が書き出すため、写し間違い(駒の並び・マナ)があれば解けなくなる。

const Forge := preload("res://tools/shorts/puzzle_solver.gd")
const Maker := preload("res://tools/shorts/puzzle_forge.gd")
const BOOK_PATH := "res://tools/shorts/puzzles.json"
## この番号までは、使うカードの決まりを広げる前に選んだ問題。
const OLD_RULE_LAST := 117
const LEDGER_PATH := "res://tools/shorts/schedule.json"
## 2026-09-27 15:00 UTC = 2026-09-28 0:00 JST。
const JST_MIDNIGHT := 1790521200

var _assert: Callable


func run(assert_true: Callable) -> void:
	_assert = assert_true
	_test_date_switches_at_jst_midnight()
	_test_tomorrow_only_when_bundled()
	_test_every_daily_is_solvable()
	_test_every_book_puzzle_is_solvable()
	_test_puzzles_use_settled_cards_only()


func _test_date_switches_at_jst_midnight() -> void:
	_assert.call(DailyPuzzle.date_key(JST_MIDNIGHT - 1) == "2026-09-27", "before JST midnight")
	_assert.call(DailyPuzzle.date_key(JST_MIDNIGHT) == "2026-09-28", "at JST midnight")


## 「次は0:00」は明日の問題が同梱されているときだけ約束する(GameDesign.md 24章)。
func _test_tomorrow_only_when_bundled() -> void:
	var last_day := 0
	for entry in _read(LEDGER_PATH):
		if String(entry["kind"]) == "puzzle":
			last_day = maxi(
				last_day, Time.get_unix_time_from_datetime_string(String(entry["date"]))
			)
	var noon := last_day + 3 * 3600
	_assert.call(
		DailyPuzzle.has_tomorrow(noon - DailyPuzzle.DAY_SECONDS),
		"the day before the last should see tomorrow"
	)
	_assert.call(
		not DailyPuzzle.has_tomorrow(noon), "the last bundled day should not promise tomorrow"
	)


func _test_every_daily_is_solvable() -> void:
	var book: Array = _read(BOOK_PATH)
	var count := 0
	for entry in _read(LEDGER_PATH):
		if String(entry["kind"]) != "puzzle":
			continue
		var date := String(entry["date"])
		var stage := DailyPuzzle.for_date(date)
		_assert.call(stage != null, "daily puzzle should be bundled: " + date)
		if stage == null:
			continue
		count += 1
		_assert.call(DailyPuzzle.is_daily(stage), "daily puzzle id should be marked: " + date)
		var answer: Array = book[int(entry["id"]) - 1]["solution"]
		_assert.call(_solves(stage, answer), "daily puzzle should be solvable: " + date)
	_assert.call(count > 0, "at least one daily puzzle should be bundled")


## 割り振る前の問題も、いまのカードとルールで正解手順が通ることを確かめる(カードの調整で手順が崩れたら気づけるように)。
func _test_every_book_puzzle_is_solvable() -> void:
	var book: Array = _read(BOOK_PATH)
	for i in book.size():
		var stage := PuzzleStageData.from_dict(book[i]["stage"], "book")
		_assert.call(
			_solves(stage, book[i]["solution"]), "book puzzle should be solvable: #%d" % (i + 1)
		)


## ランダム・山札・墓地などで結果が変わるカードを使っていないこと(Architecture.md 10.12.1節)。
func _test_puzzles_use_settled_cards_only() -> void:
	var book: Array = _read(BOOK_PATH)
	for i in range(OLD_RULE_LAST, book.size()):
		var stage := PuzzleStageData.from_dict(book[i]["stage"], "book")
		var ids: Array = stage.hand_ids.duplicate()
		for row in stage.own_units + stage.foe_units:
			var parsed := PuzzleStageData.parse_unit(row)
			if not parsed.is_empty():
				ids.append((parsed["card"] as CardData).id)
		for id: String in ids:
			var fit := Maker.usable(CardLibrary.find_by_id(id))
			_assert.call(fit, "puzzle #%d uses an unsettled card: %s" % [i + 1, id])


func _solves(stage: PuzzleStageData, answer: Array) -> bool:
	var state := Forge.build(stage)
	for action in answer:
		if not MatchAction.apply(state, _whole_numbers(action)):
			state.free()
			return false
	var solved := int(state.hp[MatchState.Side.B]) <= 0
	state.free()
	return solved


## JSONを通ると整数が小数になるため、手の番号を整数へ戻す。
func _whole_numbers(value: Variant) -> Variant:
	if value is float:
		return int(value)
	if value is Dictionary:
		var copy := {}
		for key in value:
			copy[key] = _whole_numbers(value[key])
		return copy
	return value


func _read(path: String) -> Array:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	return parsed if parsed is Array else []
