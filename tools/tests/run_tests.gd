extends SceneTree
## テストの入口。個々のスイートは別ファイルへ切り出し、ここは呼び出しと判定だけを持つ
## (このファイルが1000行の上限に達した経緯があるため)。
const SoundSettingsTests = preload("res://tools/tests/sound_settings_tests.gd")
const OnlineTests = preload("res://tools/tests/online_tests.gd")
const OnlineMatchFlowTests = preload("res://tools/tests/online_match_flow_tests.gd")
const AccountTests = preload("res://tools/tests/account_tests.gd")
const AccountServiceTests = preload("res://tools/tests/account_service_tests.gd")
const ReadFailureTests = preload("res://tools/tests/read_failure_tests.gd")
const V5RulesTests = preload("res://tools/tests/v5_rules_tests.gd")
const V5EffectTests = preload("res://tools/tests/v5_effect_tests.gd")
const V5PlaythroughTests = preload("res://tools/tests/v5_playthrough_tests.gd")
const CardDeckTests = preload("res://tools/tests/card_deck_tests.gd")
const DeviceRecordTests = preload("res://tools/tests/device_record_tests.gd")
const MulliganTests = preload("res://tools/tests/mulligan_tests.gd")
const V5VocabularyTests = preload("res://tools/tests/v5_vocabulary_tests.gd")
const StillTimeTests = preload("res://tools/tests/still_time_tests.gd")
const GraveSandTests = preload("res://tools/tests/grave_sand_tests.gd")
const EchoTimeTests = preload("res://tools/tests/echo_time_tests.gd")
const LegendEffectTests = preload("res://tools/tests/legend_effect_tests.gd")
const CardEffectPlanTests = preload("res://tools/tests/card_effect_plan_tests.gd")
const CombatPreviewTests = preload("res://tools/tests/combat_preview_tests.gd")
const ChaseSandTests = preload("res://tools/tests/chase_sand_tests.gd")
const SweepSandTests = preload("res://tools/tests/sweep_sand_tests.gd")
const ChantSandTests = preload("res://tools/tests/chant_sand_tests.gd")
const BackWaterTests = preload("res://tools/tests/back_water_tests.gd")
const BlazeSandTests = preload("res://tools/tests/blaze_sand_tests.gd")
const EarlyBellTests = preload("res://tools/tests/early_bell_tests.gd")
const FuseSandTests = preload("res://tools/tests/fuse_sand_tests.gd")
const ForesightSandTests = preload("res://tools/tests/foresight_sand_tests.gd")
const PourSandTests = preload("res://tools/tests/pour_sand_tests.gd")
const DrawSandTests = preload("res://tools/tests/draw_sand_tests.gd")
const TurncoatTests = preload("res://tools/tests/turncoat_tests.gd")
const TargetChoiceTests = preload("res://tools/tests/target_choice_tests.gd")
const MirrorSandTests = preload("res://tools/tests/mirror_sand_tests.gd")
const SealSandTests = preload("res://tools/tests/seal_sand_tests.gd")
const DuelSandTests = preload("res://tools/tests/duel_sand_tests.gd")
const PeekSandTests = preload("res://tools/tests/peek_sand_tests.gd")
const SecondEpicTests = preload("res://tools/tests/second_epic_tests.gd")
const SpellForecastTests = preload("res://tools/tests/spell_forecast_tests.gd")
const EffectChainSweepTests = preload("res://tools/tests/effect_chain_sweep_tests.gd")
const V5OnlineTests = preload("res://tools/tests/v5_online_tests.gd")
const VersionMatchTests = preload("res://tools/tests/version_match_tests.gd")
const WaitingCpuTests = preload("res://tools/tests/waiting_cpu_tests.gd")
const MatchmakingFlowTests = preload("res://tools/tests/matchmaking_flow_tests.gd")
const HourglassFormTests = preload("res://tools/tests/hourglass_form_tests.gd")
const ReadabilitySettingsTests = preload("res://tools/tests/readability_settings_tests.gd")
const MatchRecordTests = preload("res://tools/tests/match_record_tests.gd")
const PuzzleMissionTests = preload("res://tools/tests/puzzle_mission_tests.gd")
const EndlessPuzzleTests = preload("res://tools/tests/endless_puzzle_tests.gd")
const CollectionDisplayTests = preload("res://tools/tests/collection_display_tests.gd")
const DailyPuzzleTests = preload("res://tools/tests/daily_puzzle_tests.gd")
const MatchFxTests = preload("res://tools/tests/match_fx_tests.gd")
const MatchLogTests = preload("res://tools/tests/match_log_tests.gd")
const UiPaintTests = preload("res://tools/tests/ui_paint_tests.gd")
const CpuDifficultyTests = preload("res://tools/tests/cpu_difficulty_tests.gd")
const CpuSpellSearchTests = preload("res://tools/tests/cpu_spell_search_tests.gd")
const SoloModeTests = preload("res://tools/tests/solo_mode_tests.gd")
const WeeklyBossTests = preload("res://tools/tests/weekly_boss_tests.gd")
const RankTests = preload("res://tools/tests/rank_tests.gd")
const RankMonthTurnTests = preload("res://tools/tests/rank_month_turn_tests.gd")
const PvpDisplayTests = preload("res://tools/tests/pvp_display_tests.gd")
const MatchStatsSyncTests = preload("res://tools/tests/match_stats_sync_tests.gd")
const AccountSyncTests = preload("res://tools/tests/account_sync_tests.gd")
## デッキの控えの差し替え先(サインインの同期が `user://` の実データを書き換えないため)。
const TEST_DECK_SAVE := "user://test_card_decks.json"
const FunnelTests = preload("res://tools/tests/funnel_tests.gd")
const PlayTimeTests = preload("res://tools/tests/play_time_tests.gd")
const TutorialScriptTests = preload("res://tools/tests/tutorial_script_tests.gd")
const CpuDeckTests = preload("res://tools/tests/cpu_deck_tests.gd")
const CpuMatchSettingsTests = preload("res://tools/tests/cpu_match_settings_tests.gd")
const CardSetTests = preload("res://tools/tests/card_set_tests.gd")
const PackTests = preload("res://tools/tests/pack_tests.gd")
const FirstDaysTests = preload("res://tools/tests/first_days_tests.gd")
const FirstDayNotesTests = preload("res://tools/tests/first_day_notes_tests.gd")
const NoticeGiftTests = preload("res://tools/tests/notice_gift_tests.gd")
const TurnForecastTests = preload("res://tools/tests/turn_forecast_tests.gd")
const TouchScrollTests = preload("res://tools/tests/touch_scroll_tests.gd")
const SandGrainsTests = preload("res://tools/tests/sand_grains_tests.gd")
const GlassSwingTests = preload("res://tools/tests/glass_swing_tests.gd")
const PagePullTests = preload("res://tools/tests/page_pull_tests.gd")
const PlankPressTests = preload("res://tools/tests/plank_press_tests.gd")
const HeadingGlyphTests = preload("res://tools/tests/heading_glyph_tests.gd")
const WaitAgainTests = preload("res://tools/tests/wait_again_tests.gd")
const BackstageTests = preload("res://tools/tests/backstage_tests.gd")

const PART_ARG := "--part="
const PARTS := ["rules", "chain", "screens", "online"]
const SHARD_ARG := "--shard="

var _failures := 0


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	# アカウントの同期(Architecture.md 10.23節)が実データを書き換えないよう、先に控えを差し替える。
	CardDeckSave.save_path = TEST_DECK_SAVE
	SoloProgress.reset_for_test()
	PuzzleProgress.reset_for_test()
	DailyMissionService.reset_for_test()
	var part := _part()
	if part in ["", "rules"]:
		_run_rules()
	if part in ["", "chain"]:
		var shard := _shard()
		EffectChainSweepTests.new().run(_assert_true, shard.x, shard.y)
	if part in ["", "screens"]:
		_run_screens()
	if part in ["", "online"]:
		await _run_online()

	DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_DECK_SAVE))
	if _failures == 0:
		print("tests passed")
		quit(0)
	else:
		printerr("tests failed: ", _failures)
		quit(1)


## `-- --part=rules|chain|screens|online` で1組だけ回す(同時に回して待ち時間を縮めるため)。無ければ全部。
func _part() -> String:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with(PART_ARG):
			var part := arg.trim_prefix(PART_ARG)
			_assert_true(part in PARTS, "知らない組: %s" % part)
			return part
	return ""


## `-- --part=chain --shard=0/4` で、時間のかかる総当たりを分けた1組だけ回す。x が番号、y が組の数。
func _shard() -> Vector2i:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with(SHARD_ARG):
			var pair := arg.trim_prefix(SHARD_ARG).split("/")
			var shard := Vector2i(int(pair[0]), int(pair[1]))
			_assert_true(shard.y > 0 and shard.x < shard.y, "知らない分け方: %s" % arg)
			return shard
	return Vector2i(0, 1)


func _run_rules() -> void:
	_test_match_clock_ticks_down_and_times_out()
	_test_match_clock_resets_only_when_the_turn_changes_sides()
	V5RulesTests.new().run(_assert_true)
	V5EffectTests.new().run(_assert_true)
	V5PlaythroughTests.new().run(_assert_true)
	CardDeckTests.new().run(_assert_true)
	DeviceRecordTests.new().run(_assert_true)
	MulliganTests.new().run(_assert_true)
	V5VocabularyTests.new().run(_assert_true)
	StillTimeTests.new().run(_assert_true)
	GraveSandTests.new().run(_assert_true)
	EchoTimeTests.new().run(_assert_true)
	LegendEffectTests.new().run(_assert_true)
	CardEffectPlanTests.new().run(_assert_true)
	CombatPreviewTests.new().run(_assert_true)
	ChaseSandTests.new().run(_assert_true)
	SweepSandTests.new().run(_assert_true)
	ChantSandTests.new().run(_assert_true)
	BackWaterTests.new().run(_assert_true)
	BlazeSandTests.new().run(_assert_true)
	EarlyBellTests.new().run(_assert_true)
	FuseSandTests.new().run(_assert_true)
	ForesightSandTests.new().run(_assert_true)
	PourSandTests.new().run(_assert_true)
	DrawSandTests.new().run(_assert_true)
	TurncoatTests.new().run(_assert_true)
	TargetChoiceTests.new().run(_assert_true)
	MirrorSandTests.new().run(_assert_true)
	SealSandTests.new().run(_assert_true)
	DuelSandTests.new().run(_assert_true)
	PeekSandTests.new().run(_assert_true)
	SecondEpicTests.new().run(_assert_true)
	SpellForecastTests.new().run(_assert_true)
	TurnForecastTests.new().run(_assert_true)
	V5SpellTests.new().run(_assert_true)


func _run_screens() -> void:
	EmblemFxTests.new().run(_assert_true)
	HourglassFormTests.new().run(_assert_true)
	ReadabilitySettingsTests.new().run(_assert_true)
	PuzzleMissionTests.new().run(_assert_true)
	EndlessPuzzleTests.new().run(_assert_true)
	DailyPuzzleTests.new().run(_assert_true)
	CollectionDisplayTests.new().run(_assert_true)
	MatchFxTests.new().run(_assert_true)
	MatchLogTests.new().run(_assert_true)
	UiPaintTests.new().run(_assert_true)
	CpuDifficultyTests.new().run(_assert_true)
	CpuSpellSearchTests.new().run(_assert_true)
	SoloModeTests.new().run(_assert_true)
	WeeklyBossTests.new().run(_assert_true)


func _run_online() -> void:
	var rank_tests := RankTests.new()
	await rank_tests.run(_assert_true)
	var rank_month_turn := RankMonthTurnTests.new()
	await rank_month_turn.run(_assert_true)
	PvpDisplayTests.new().run(_assert_true)
	SoundSettingsTests.new().run(_assert_true)
	OnlineTests.new().run(_assert_true)
	AccountTests.new().run(_assert_true)
	# 送受信の流れだけはawaitを挟むため、コルーチンの実行中に解放されないよう参照を持つ
	var flow_tests := OnlineMatchFlowTests.new()
	await flow_tests.run(_assert_true)
	var v5_online := V5OnlineTests.new()
	await v5_online.run(_assert_true)
	var version_match := VersionMatchTests.new()
	await version_match.run(_assert_true)
	var backstage := BackstageTests.new()
	await backstage.run(_assert_true)
	var matchmaking_flow := MatchmakingFlowTests.new()
	await matchmaking_flow.run(_assert_true)
	var match_records := MatchRecordTests.new()
	await match_records.run(_assert_true)
	await MatchStatsSyncTests.new().run(_assert_true)
	await AccountSyncTests.new().run(_assert_true)
	await FunnelTests.new().run(_assert_true)
	await PlayTimeTests.new().run(_assert_true)
	var waiting_cpu := WaitingCpuTests.new()
	await waiting_cpu.run(_assert_true)
	var wait_again := WaitAgainTests.new()
	await wait_again.run(_assert_true)
	TutorialScriptTests.new().run(_assert_true)
	CpuDeckTests.new().run(_assert_true)
	CpuMatchSettingsTests.new().run(_assert_true)
	CardSetTests.new().run(_assert_true)
	var first_days := FirstDaysTests.new()
	await first_days.run(_assert_true)
	await FirstDayNotesTests.new().run(_assert_true)
	var notice_gift := NoticeGiftTests.new()
	await notice_gift.run(_assert_true)
	var account_service := AccountServiceTests.new()
	await account_service.run(_assert_true)
	await PackTests.new().run(_assert_true)
	var read_failure := ReadFailureTests.new()
	await read_failure.run(_assert_true)
	var touch_scroll := TouchScrollTests.new()
	await touch_scroll.run(_assert_true, root)
	var sand_grains := SandGrainsTests.new()
	await sand_grains.run(_assert_true, root)
	GlassSwingTests.new().run(_assert_true)
	PagePullTests.new().run(_assert_true)
	PlankPressTests.new().run(_assert_true)
	HeadingGlyphTests.new().run(_assert_true)


func _test_match_clock_ticks_down_and_times_out() -> void:
	var clock := MatchClock.new(10.0)
	clock.start_turn(MatchState.Side.A)
	var timed_out_side := [-1]
	clock.time_out.connect(func(side: int) -> void: timed_out_side[0] = side)

	clock.tick(4.0)
	_assert_true(
		clock.get_remaining(MatchState.Side.A) == 6.0, "tick should subtract delta from remaining"
	)
	_assert_true(timed_out_side[0] == -1, "time_out should not fire before remaining reaches 0")

	clock.tick(10.0)
	_assert_true(clock.get_remaining(MatchState.Side.A) == 0.0, "remaining should clamp at 0")
	_assert_true(timed_out_side[0] == MatchState.Side.A, "time_out should fire for the active side")
	_assert_true(not clock.running, "clock should stop running after timing out")


## 持ち時間は1手番ぶん(GameDesign.md 5章)。手番が移ったときだけ戻し、
## 同じ手番のうちに何度も指しても戻さない(戻すと指し続ける限り尽きなくなる)。
func _test_match_clock_resets_only_when_the_turn_changes_sides() -> void:
	var clock := MatchClock.new(10.0)
	clock.start_turn(MatchState.Side.A)
	clock.tick(3.0)
	clock.start_turn(MatchState.Side.A)
	_assert_true(
		clock.get_remaining(MatchState.Side.A) == 7.0,
		"playing again in the same turn should not refill the clock"
	)
	clock.start_turn(MatchState.Side.B)
	_assert_true(clock.active_side == MatchState.Side.B, "the clock should follow the new turn")
	_assert_true(
		clock.get_remaining(MatchState.Side.B) == 10.0, "a new turn should refill that side"
	)
	_assert_true(
		clock.get_remaining(MatchState.Side.A) == 7.0, "the side that just moved keeps its value"
	)
	clock.tick(10.0)
	clock.start_turn(MatchState.Side.A)
	_assert_true(clock.get_remaining(MatchState.Side.A) == 10.0, "coming back around refills again")


func _assert_true(condition: bool, message: String) -> void:
	if condition:
		return
	_failures += 1
	printerr("assert failed: ", message)
