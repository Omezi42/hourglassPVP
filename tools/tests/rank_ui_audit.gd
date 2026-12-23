extends SceneTree
## ランク画面・結果の画面の★・昇格の場面の合格基準(機械で測れるもの。`SandAudit`)を縦横で確かめる。
## あわせて、昇格したときだけ結果の画面を出る前に場面がはさまることを見る。通信はしない(表の中身を直に渡す)。
## 引数 `-- landscape` / `-- portrait` で向きを絞る(省略で両方)。

const SETTLE_SECONDS := 0.9
const RESULT_SECONDS := 3.4
const PROMOTION_SECONDS := 4.0
const LONG_NAME := "いちばん長い名前の人"
const LONG_TITLE := "駆け出し決闘者"
const MOVES := 14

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
	var args := OS.get_cmdline_user_args()
	for portrait: bool in [false, true]:
		if args.has("portrait" if not portrait else "landscape"):
			continue
		_portrait = portrait
		_side = "portrait" if portrait else "landscape"
		ScreenOrientation.force_portrait_for_test(portrait)
		_stage.size = ScreenOrientation.base_size()
		await _audit_screen()
		await _audit_results()
	ScreenOrientation.force_portrait_for_test(false)
	_audit.finish()
	if _audit.checked != _expected:
		_audit.problems.append("測った画面が %d/%d しかない" % [_audit.checked, _expected])
	for line in _audit.problems:
		print(line)
	if _audit.problems.is_empty():
		print("rank ui audit passed")
	else:
		print("rank ui audit FAILED: %d" % _audit.problems.size())
	quit()


func _measure(name: String, screen: Control, seconds := SETTLE_SECONDS) -> void:
	await create_timer(seconds).timeout
	_expected += 1
	await _audit.check("%s/%s" % [_side, name], screen, _portrait)


func _expect(ok: bool, what: String) -> void:
	if not ok:
		_audit.problems.append("%s: %s" % [_side, what])


func _profile(tier: String, stars: int, rating := 0, streak := 0) -> void:
	AccountService._profile = {
		"display_name": LONG_NAME,
		"rank_season": RankProgress.current_season_key(),
		"rank_tier": tier,
		"rank_stars": stars,
		"rank_rating": rating,
		"rank_win_streak": streak,
		"rank_peak_tier": tier,
	}


func _rows(count: int, weekly: bool) -> Array[RankLedger.Row]:
	var ladder := RankRules.ladder()
	var rows: Array[RankLedger.Row] = []
	for i in count:
		var row := RankLedger.Row.new()
		row.rank = i + 1
		row.name = LONG_NAME
		if weekly:
			row.wins = 128 - i
		else:
			row.title = LONG_TITLE
			row.standing = RankStanding.new()
			row.standing.tier = ladder[maxi(ladder.size() - 1 - i / 2, 0)]
			row.standing.rating = 1600 - i
			row.standing.stars = i % 3
		rows.append(row)
	return rows


func _audit_screen() -> void:
	_profile("silver2", 2, 0, 12)
	var screen := CardRankScreen.new()
	_stage.add_child(screen)
	SoundBank.wire_tree(screen)
	screen.visible = true
	screen.settle()
	screen.open()
	var ledger := screen._ledger
	await _measure("取得できない", screen)
	_expect(ledger._message == RankLedger.LOAD_FAILED, "通信できないのに失敗と出ない")
	_expect(ledger._own != null, "失敗すると自分の行が消える")
	var own := ledger._own
	ledger.expect(CardRankScreen.SEASON_TITLE, CardRankScreen.SEASON_NOTE % [12, 30], own)
	await _measure("読み込み", screen)
	ledger.show_rows(_rows(CardRankScreen.LEADERBOARD_LIMIT, false), own, "")
	await _measure("ランキング", screen)
	var bar := ledger._scroll.get_v_scroll_bar()
	_expect(bar.max_value > bar.page, "30人の表が送れない")
	ledger.show_rows([], own, CardRankScreen.SEASON_EMPTY)
	await _measure("空の表", screen)
	screen._switch.pressed.emit()
	await process_frame
	_expect(screen._switch.label == CardRankScreen.TO_SEASON, "押しても字が替わらない")
	ledger.show_rows(_rows(WeeklyRankBoard.LIMIT, true), null, "")
	ledger.ask_to_sign_in()
	await _measure("今週の勝利数", screen)
	for tier: String in ["bronze1", "gold5", RankRules.PLATINUM_KEY]:
		_profile(tier, 0, 1284)
		screen._show_own()
		await _measure("段位 " + tier, screen)
		_expect(_stands_on(screen._slope, tier), "器が %s の上に立たない" % tier)
	_turn(screen)
	await _measure("向きが変わる", screen)
	_turn(screen)
	screen.queue_free()
	await process_frame


func _stands_on(slope: RankSlope, tier: String) -> bool:
	var foot := slope._foot(RankRules.ladder().find(tier)) + Vector2(0.0, RankSlope.BURY)
	return slope.figure.position.is_equal_approx(foot)


func _turn(screen: CardRankScreen) -> void:
	_portrait = not _portrait
	ScreenOrientation.force_portrait_for_test(_portrait)
	_stage.size = ScreenOrientation.base_size()
	screen.apply_orientation(_portrait)


func _audit_results() -> void:
	_profile("gold4", 2)
	await _audit_result("★が増える", true, false)
	_profile("gold4", 2)
	await _audit_result("★が減る", false, false)
	_profile(RankRules.PLATINUM_KEY, 0, 996)
	await _audit_result("レート", false, false)
	_profile("gold5", 3)
	await _audit_result("昇格", true, true)


func _audit_result(name: String, won: bool, promotes: bool) -> void:
	var result := CardMatchResult.new()
	_stage.add_child(result)
	var left := [0]
	result.matchmaking_pressed.connect(func() -> void: left[0] += 1)
	result.show_for(_outcome(won))
	await _measure("結果 " + name, result, RESULT_SECONDS)
	result.main.pressed.emit()
	_expect(left[0] == (0 if promotes else 1), "%s: 出る順番が違う" % name)
	if promotes:
		var scene: RankPromotion = null
		for child in result.get_children():
			if child is RankPromotion:
				scene = child
		_expect(scene != null, "昇格しても場面が出ない")
		if scene != null:
			await create_timer(SETTLE_SECONDS).timeout
			scene._settle()
			_expected += 1
			await _audit.check("%s/昇格の場面" % _side, scene, _portrait)
			await create_timer(PROMOTION_SECONDS).timeout
			_expect(left[0] == 1, "昇格の場面のあと、次へ進まない(%d回)" % left[0])
	result.queue_free()
	await process_frame


func _outcome(won: bool) -> CardMatchResult.Outcome:
	var state := MatchState.new()
	state.board = {0: [], 1: []}
	state.winner = 0 if won else 1
	state.hp = {0: 20, 1: 0} if won else {0: 0, 1: 20}
	state.turn_count = MOVES
	var outcome := CardMatchResult.Outcome.new()
	outcome.state = state
	outcome.my_side = 0
	outcome.next = CardMatchResult.Next.MATCHMAKING
	outcome.names = ["あなた", LONG_NAME]
	outcome.reward = MatchReward.new()
	outcome.reward.gold = 30
	outcome.rank = RankChange.of(won, MOVES)
	return outcome
