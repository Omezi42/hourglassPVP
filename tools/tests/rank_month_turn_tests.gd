extends RefCounted
## 対局のあいだに月をまたいだときの段位(GameDesign.md 28章「シーズン」)。結果の画面の★と、書き込まれる★が
## 同じになること、前のシーズンの報酬と「前のシーズンの成績」を取りこぼさないことを見る。

const FakeClient = preload("res://tools/tests/fake_firestore_client.gd")
const MOVES := RankProgress.MIN_MOVES
## どの日から戻っても、前の月に入る長さ。
const MONTH_SECONDS := 31.0 * 86400.0

## 12月の最後の1分と、1月になって5分。どちらも日本時間。
const LAST_MINUTE := "2026-12-31T14:59:00"
const NEW_YEAR := "2026-12-31T15:05:00"
const WIN_GOLD := 30


func run(assert_true: Callable) -> void:
	await _test_shown_and_written_agree(assert_true)
	await _test_turns_the_season_at_midnight(assert_true)
	await _test_reward_and_ceremony_are_kept(assert_true)
	await _test_reward_is_paid_once(assert_true)
	await _test_next_match_during_the_write(assert_true)
	await _test_unread_season_is_left_alone(assert_true)
	await _test_other_device_is_ahead(assert_true)
	await _test_missing_season_keeps_stars(assert_true)
	await _test_reward_survives_an_unread_profile(assert_true)
	await _test_reward_is_not_paid_by_two_devices(assert_true)
	AccountService.reset()


static func _at(date: String) -> float:
	return float(Time.get_unix_time_from_datetime_string(date))


static func _saved(seat: Dictionary) -> Dictionary:
	return seat["client"].store[seat["path"]]["fields"]


static func _finish(seat: Dictionary, won: bool, date: String) -> void:
	await RankProgress.apply_result(
		seat["client"], seat["host"], seat["uid"], won, MOVES, _at(date)
	)


func _seat(fields: Dictionary) -> Dictionary:
	AccountService.reset()
	var tree := Engine.get_main_loop() as SceneTree
	var auth := FirebaseAuth.new(null)
	auth.uid = "uid-month-turn"
	var client = FakeClient.new(auth)
	tree.root.add_child(client)
	var path := AccountService.path(auth.uid)
	client.store[path] = {"fields": fields, "update_time": "start"}
	AccountService.apply_local_fields(fields)
	return {"client": client, "host": tree.root, "uid": auth.uid, "path": path}


func _late_gold(season: String) -> Dictionary:
	return {
		"rank_season": season,
		"rank_tier": "gold3",
		"rank_stars": 2,
		"rank_win_streak": 4,
		"rank_peak_tier": "gold3",
		"rank_reward_claimed_season": "",
		"currency": 100,
	}


## 先月のうちに待機へ入り、今月になってから終わった対局。
func _test_shown_and_written_agree(assert_true: Callable) -> void:
	var last_month := RankProgress.current_season_key(
		Time.get_unix_time_from_system() - MONTH_SECONDS
	)
	for won: bool in [true, false]:
		var seat := _seat(_late_gold(last_month))
		var shown := RankChange.of(won, MOVES)
		await RankProgress.apply_result(seat["client"], seat["host"], seat["uid"], won, MOVES)
		var written: Dictionary = seat["client"].store[seat["path"]]["fields"]
		var tag := "月をまたいだ%s" % ("勝ち" if won else "負け")
		assert_true.call(
			written["rank_tier"] == shown.after.tier and written["rank_stars"] == shown.after.stars,
			(
				"%s: 結果の画面は %s ★%d、書き込みは %s ★%d"
				% [
					tag,
					shown.after.tier,
					shown.after.stars,
					written["rank_tier"],
					written["rank_stars"]
				]
			)
		)
		assert_true.call(
			written["rank_season"] == RankProgress.current_season_key(),
			"%s: 新しいシーズンの対局として残ること(いまは %s)" % [tag, written["rank_season"]]
		)
		seat["client"].queue_free()


## 日付を月末と月初へ差し替えて、出す★(`standing()` から1局進めたもの)と書いた★を比べる。
func _test_turns_the_season_at_midnight(assert_true: Callable) -> void:
	for date: String in [LAST_MINUTE, NEW_YEAR]:
		var seat := _seat(_late_gold("2026-12"))
		var shown := RankProgress.after(RankProgress.standing(_at(date)), true)
		await _finish(seat, true, date)
		var written := RankProgress._standing_in(_saved(seat))
		assert_true.call(written == shown, "%s: 出した段位 %s と書いた段位 %s が同じこと" % [date, shown, written])
		var season := "2026-12" if date == LAST_MINUTE else "2027-01"
		assert_true.call(_saved(seat)["rank_season"] == season, "%s: %s の対局に数えること" % [date, season])
		assert_true.call(
			(
				_saved(seat)["rank_progress_score"]
				== RankRules.progress_score(written["tier"], written["stars"], written["rating"])
			),
			"%s: 順位表の並びの値も同じ段位であること" % date
		)
		seat["client"].queue_free()


## 切り替えは対局の終わりに済むが、「前のシーズンの成績」は次に開いた画面が1度だけ出す。
func _test_reward_and_ceremony_are_kept(assert_true: Callable) -> void:
	var seat := _seat(_late_gold("2026-12"))
	# 対局の砂金と同時に書くので、どちらかがもう一方を消さないことも見る。
	_finish(seat, true, NEW_YEAR)
	await AccountService.grant(seat["client"], seat["uid"], WIN_GOLD, false)
	var tree := Engine.get_main_loop() as SceneTree
	while _saved(seat)["rank_season"] == "2026-12":
		await tree.process_frame
	var gold: int = RankProgress.SEASON_REWARDS["gold"]
	assert_true.call(
		_saved(seat)["currency"] == 100 + gold + WIN_GOLD,
		"月末報酬と対局の砂金が両方入ること(いまは %d)" % _saved(seat)["currency"]
	)
	assert_true.call(_saved(seat)["rank_reward_claimed_season"] == "2026-12", "受け取り済みの印が付くこと")
	var shown := await RankProgress.ensure_current_season(
		seat["client"], seat["uid"], _at(NEW_YEAR)
	)
	assert_true.call(
		shown == {"transitioned": true, "peak_tier": "gold3", "reward": gold},
		"次に開いた画面が、前のシーズンの成績を出せること(いまは %s)" % shown
	)
	shown = await RankProgress.ensure_current_season(seat["client"], seat["uid"], _at(NEW_YEAR))
	assert_true.call(not shown["transitioned"], "前のシーズンの成績は1度だけであること")
	assert_true.call(AccountService.rank_stars() == 1, "成績を出しても、月初の1勝の★が残ること")
	seat["client"].queue_free()


func _test_reward_is_paid_once(assert_true: Callable) -> void:
	var fields := _late_gold("2026-12")
	fields["rank_reward_claimed_season"] = "2026-12"
	var seat := _seat(fields)
	await _finish(seat, false, NEW_YEAR)
	assert_true.call(_saved(seat)["currency"] == 100, "受け取り済みの月末報酬を、もう一度渡さないこと")
	seat["client"].queue_free()


## 結果を書き終える前に「再度マッチング」を押しても、報酬と成績の窓は1度だけ。
func _test_next_match_during_the_write(assert_true: Callable) -> void:
	var seat := _seat(_late_gold("2026-12"))
	_finish(seat, true, NEW_YEAR)
	var first := await RankProgress.ensure_current_season(
		seat["client"], seat["uid"], _at(NEW_YEAR)
	)
	var second := await RankProgress.ensure_current_season(
		seat["client"], seat["uid"], _at(NEW_YEAR)
	)
	var gold: int = RankProgress.SEASON_REWARDS["gold"]
	assert_true.call(
		_saved(seat)["currency"] == 100 + gold,
		"書き込みの途中で次の待機へ入っても、報酬は1度だけであること(いまは %d)" % _saved(seat)["currency"]
	)
	assert_true.call(
		first["transitioned"] and first["reward"] == gold and not second["transitioned"],
		"書き込みの途中で次の待機へ入っても、成績は1度だけ出ること"
	)
	assert_true.call(_saved(seat)["rank_stars"] == 1, "書き込みの途中で次の待機へ入っても、月初の1勝が残ること")
	seat["client"].queue_free()


## 読めなかったときは何も書かず、次に開いた画面が切り替える。
func _test_unread_season_is_left_alone(assert_true: Callable) -> void:
	var seat := _seat(_late_gold("2026-12"))
	seat["client"].fail_reads = 1
	await _finish(seat, true, NEW_YEAR)
	assert_true.call(_saved(seat) == _late_gold("2026-12"), "読めなかった対局では、前のシーズンの値を変えないこと")
	var shown := await RankProgress.ensure_current_season(
		seat["client"], seat["uid"], _at(NEW_YEAR)
	)
	assert_true.call(
		shown["transitioned"] and _saved(seat)["currency"] == 900, "次に開いた画面が、報酬を渡して切り替えること"
	)
	seat["client"].queue_free()


func _test_other_device_is_ahead(assert_true: Callable) -> void:
	var fields := _late_gold("2027-01")
	var seat := _seat(fields)
	await _finish(seat, true, LAST_MINUTE)
	assert_true.call(_saved(seat) == fields, "次のシーズンへ進んだ段位に、前の月の1局を足さないこと")
	seat["client"].queue_free()


## シーズンの印がまだ無い段位(始めの確認に失敗したまま対局した)は、★を残して印だけ付ける。
func _test_missing_season_keeps_stars(assert_true: Callable) -> void:
	var seat := _seat({"rank_tier": "bronze2", "rank_stars": 1, "rank_peak_tier": "bronze2"})
	await _finish(seat, false, NEW_YEAR)
	assert_true.call(
		_saved(seat)["rank_season"] == "2027-01" and _saved(seat)["rank_tier"] == "bronze2",
		"印の無い段位は、そのまま今のシーズンのものになること"
	)
	seat["client"].queue_free()


## サインインのときにプロフィールを読めなかった端末でも、月末報酬を渡してから切り替える。
func _test_reward_survives_an_unread_profile(assert_true: Callable) -> void:
	var seat := _seat(_late_gold("2026-12"))
	AccountService.reset()
	seat["client"].fail_reads = 1
	await AccountService.load_profile(seat["client"], seat["uid"])
	assert_true.call(AccountService.rank_season().is_empty(), "読めなかったプロフィールは、シーズンが空であること")
	var shown := await RankProgress.ensure_current_season(
		seat["client"], seat["uid"], _at(NEW_YEAR)
	)
	var gold: int = RankProgress.SEASON_REWARDS["gold"]
	assert_true.call(
		_saved(seat)["currency"] == 100 + gold,
		"プロフィールを読み損ねても、月末報酬を渡すこと(いまは %d)" % _saved(seat)["currency"]
	)
	assert_true.call(
		shown == {"transitioned": true, "peak_tier": "gold3", "reward": gold},
		"プロフィールを読み損ねても、前のシーズンの成績を出せること(いまは %s)" % shown
	)
	assert_true.call(AccountService.currency() == 100 + gold, "手元の砂金も、保存した額になること")
	seat["client"].queue_free()


## ほかの端末がもう切り替えていたら、手元の控えが前のシーズンのままでも、報酬も成績もくり返さない。
func _test_reward_is_not_paid_by_two_devices(assert_true: Callable) -> void:
	var seat := _seat(_late_gold("2026-12"))
	var turned := _late_gold("2027-01")
	turned.merge({"rank_reward_claimed_season": "2026-12", "currency": 900}, true)
	seat["client"].store[seat["path"]]["fields"] = turned
	var shown := await RankProgress.ensure_current_season(
		seat["client"], seat["uid"], _at(NEW_YEAR)
	)
	assert_true.call(
		_saved(seat)["currency"] == 900,
		"ほかの端末が受け取った月末報酬を、もう一度渡さないこと(いまは %d)" % _saved(seat)["currency"]
	)
	assert_true.call(not shown["transitioned"], "ほかの端末で見た成績を、もう一度出さないこと")
	assert_true.call(AccountService.rank_season() == "2027-01", "手元の段位が、進んだ先のものになること")
	seat["client"].queue_free()
