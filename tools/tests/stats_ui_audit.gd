extends SceneTree
## 戦績の画面の合格基準(機械で測れるもの。`SandAudit`)を縦横で確かめる。
## あわせて、砂丘の高さが勝率どおりか・横へ送る・開いたときだけ盛り上がることを見る。
## 引数 `-- landscape` / `-- portrait` で向きを絞る(省略で両方)。

const RISE_SECONDS := 1.4
const TURN_SECONDS := 0.7
const LONG_DECK := "いちばん長いデッキの名前です、ね"

## `SandAudit` より先に部品を読む(`SandAudit` から読み始めると、終了のときに Godot が落ちる)。
var _parts := SandWord
var _audit: SandAudit
var _stage: SubViewport
var _side := ""
var _portrait := false
var _expected := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	_audit = SandAudit.new()
	_stage = SubViewport.new()
	root.add_child(_stage)
	MatchStats.reset_for_test({})
	var args := OS.get_cmdline_user_args()
	for portrait: bool in [false, true]:
		if args.has("portrait" if not portrait else "landscape"):
			continue
		_portrait = portrait
		_side = "portrait" if portrait else "landscape"
		ScreenOrientation.force_portrait_for_test(portrait)
		_stage.size = ScreenOrientation.base_size()
		await _audit_screen()
	ScreenOrientation.force_portrait_for_test(false)
	_audit.finish()
	if _audit.checked != _expected:
		_audit.problems.append("測った画面が %d/%d しかない" % [_audit.checked, _expected])
	for line in _audit.problems:
		print(line)
	if _audit.problems.is_empty():
		print("stats ui audit passed")
	else:
		print("stats ui audit FAILED: %d" % _audit.problems.size())
	quit()


func _measure(name: String, screen: Control, seconds: float) -> void:
	await create_timer(seconds).timeout
	_expected += 1
	await _audit.check("%s/%s" % [_side, name], screen, _portrait)


func _expect(ok: bool, what: String) -> void:
	if not ok:
		_audit.problems.append("%s: %s" % [_side, what])


func _tally(name: String, games: int, wins: int) -> StatsRecord.Tally:
	var made := StatsRecord.Tally.new()
	made.name = name
	made.games = games
	made.wins = wins
	made.turns = games * 14
	made.lead = CardLibrary.sorted_by_cost()[0]
	return made


## 桁の多い通算と、`count` 個の構築。
func _record(count: int) -> StatsRecord:
	var record := StatsRecord.new()
	record.total = _tally("", 12840, 12840)
	for kind: int in StatsRecord.KINDS:
		record.kinds.append(_tally(StatsRecord.KINDS[kind], 12840, 12840))
	for i in count:
		record.decks.append(_tally(LONG_DECK, 1200 - i, (1200 - i) * (i % 6) / 5))
	return record


func _audit_screen() -> void:
	var screen := CardStatsScreen.new()
	_stage.add_child(screen)
	SoundBank.wire_tree(screen)
	screen.visible = true
	screen.settle()
	screen.open()
	await _measure("記録なし", screen, RISE_SECONDS)
	screen.show_record(_record(MatchStats.DECK_LIMIT))
	var dunes := screen._dunes
	_expect(is_zero_approx(dunes._grown[-1]), "開いたときに砂丘が平らから始まらない")
	await _measure("1組目", screen, RISE_SECONDS)
	_expect_heights(dunes)
	_expect(screen._previous.disabled and not screen._next.disabled, "1組目で前へ送れる")
	for i in dunes.page_count() - 1:
		screen._next.pressed.emit()
		await _measure("%d組目" % (i + 2), screen, TURN_SECONDS)
		_expect_heights(dunes)
	_expect(screen._next.disabled, "最後の組で次へ送れる")
	_turn(screen)
	_expect(is_equal_approx(dunes._grown[0], 1.0), "向きの切り替えで盛り上がり直す")
	await _measure("向きが変わる", screen, TURN_SECONDS)
	_turn(screen)
	var record := _record(3)
	record.decks[1].lead = null
	record.decks[2].games = 2
	screen.show_record(record)
	await _measure("名前の引けない構築と少ない対局", screen, RISE_SECONDS)
	_expect(not screen._next.visible, "5つに収まるのに横へ送る字が出る")
	_expect(dunes._hollow.visible, "名前の引けない構築の頂にくぼみが無い")
	screen.queue_free()
	await process_frame


## 頂の高さと、地形の尾根の高さが勝率どおりか。
func _expect_heights(dunes: StatsDunes) -> void:
	var sand := SandLand.front_of(StatsDunes.POSE, 0)
	_expect(sand.crest.size() <= SandScene.CRESTS, "尾根の点が多すぎる")
	var rows := dunes._shown()
	for i in rows.size():
		var peak := dunes._peak(i)
		var height := dunes._plan.base - peak.y
		_expect(is_equal_approx(height, rows[i].rate() * dunes._plan.full), "砂丘の高さが勝率と違う")
		_expect(absf(sand.crest_at(peak.x) - peak.y) < 0.5, "地形の尾根が頂に合わない")


func _turn(screen: CardStatsScreen) -> void:
	_portrait = not _portrait
	ScreenOrientation.force_portrait_for_test(_portrait)
	_stage.size = ScreenOrientation.base_size()
	screen.apply_orientation(_portrait)
