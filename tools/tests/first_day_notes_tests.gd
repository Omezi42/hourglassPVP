extends RefCounted
## 初日・最初の負け・誘導対局のあとの導線(GameDesign.md 9章・18章・23章)を確かめる。
##
## **確かめたいのは3点。**初めて遊んだ日だけ明日のミッションを予告すること、誘導対局の結果の画面が
## 「遠征へ」の1つに絞られること、初めてのCPU戦の敗北でだけ「ルール」への導線が出ること。

const TEST_UI_SAVE := "user://first_day_notes_ui_state.json"
const OLD_DATE := "2000-01-01"
const POINT_SIZE := Vector2(1280, 720)

var _assert: Callable


func run(assert_true: Callable) -> void:
	_assert = assert_true
	_test_tomorrow_mission_line()
	await _test_result_panel_buttons()


func _test_tomorrow_mission_line() -> void:
	DirAccess.remove_absolute(TEST_UI_SAVE)
	UiState._save_path = TEST_UI_SAVE
	UiState._loaded = false
	UiState._state = {}
	_assert.call(
		CardMatchOutcome.tomorrow_mission_line().is_empty(),
		"a device without a first play date is not a first day"
	)
	UiState.mark_first_play_date(OLD_DATE)
	UiState.mark_first_play_date(DailyMissionService.today())
	_assert.call(UiState.first_play_date() == OLD_DATE, "the first play date is only written once")
	_assert.call(
		CardMatchOutcome.tomorrow_mission_line().is_empty(), "no preview after the first day"
	)

	UiState._state = {}
	UiState.mark_first_play_date(DailyMissionService.today())
	var mission := DailyMissionService.tomorrow_preview()
	_assert.call(not mission.is_empty(), "tomorrow has a mission to preview")
	_assert.call(
		DailyMissionService.tomorrow() > DailyMissionService.today(), "tomorrow is a later date"
	)
	var line := CardMatchOutcome.tomorrow_mission_line()
	_assert.call(line.begins_with("明日のミッション ・ "), "the preview line: " + line)
	_assert.call(line.contains(str(mission["text"])), "the line names the mission: " + line)
	_assert.call(line.contains(str(int(mission["reward"]))), "the line names the reward: " + line)
	_assert.call(
		str(mission["id"]) in DailyMissionService._pick(DailyMissionService.tomorrow()),
		"the previewed mission is one of tomorrow's three"
	)

	UiState._save_path = UiState.SAVE_PATH
	UiState._loaded = false
	UiState._state = {}
	DirAccess.remove_absolute(TEST_UI_SAVE)


func _test_result_panel_buttons() -> void:
	var tree := Engine.get_main_loop() as SceneTree
	var result := CardMatchResult.new()
	result.size = POINT_SIZE
	tree.root.add_child(result)
	var state := MatchState.new()
	for side in [MatchState.Side.A, MatchState.Side.B]:
		state.board[side] = []
	state.winner = MatchState.Side.A
	state.hp[MatchState.Side.A] = 10
	state.hp[MatchState.Side.B] = 0
	var counts := [0, 0]
	result.expedition_pressed.connect(func() -> void: counts[0] += 1)
	result.rules_pressed.connect(func() -> void: counts[1] += 1)

	result.show_for(_outcome(state, CardMatchResult.Next.EXPEDITION, true))
	_assert.call(result.main.label == CardMatchResult.EXPEDITION_LABEL, "it leads to the solo mode")
	_assert.call(result.small.is_empty(), "the tutorial result keeps its one plank")
	_assert.call(result.link == null, "no rules link after the tutorial")
	_assert.call(
		result.main.mouse_filter == Control.MOUSE_FILTER_IGNORE,
		"the planks cannot be pressed until they have risen"
	)
	result.main.pressed.emit()
	_assert.call(counts[0] == 1 and counts[1] == 0, "the plank asks for the expedition")

	state.winner = MatchState.Side.B
	result.show_for(_outcome(state, CardMatchResult.Next.REMATCH, true))
	_assert.call(result.small.size() == 2, "the log and the way home come back")
	_assert.call(
		result.main.label == CardMatchResult.REMATCH_LABEL, "a normal CPU result offers a rematch"
	)
	_assert.call(result.link != null, "the first loss offers the rules")
	result.link.pressed.emit()
	_assert.call(counts[1] == 1, "the link asks for the rules screen")
	result.main.pressed.emit()
	_assert.call(counts[0] == 1, "a rematch is not the expedition")

	result.show_for(_outcome(state, CardMatchResult.Next.HOME, false))
	_assert.call(result.link == null, "later losses do not offer the rules")
	_assert.call(
		result.main.label == CardMatchResult.HOME_LABEL and result.small.size() == 1,
		"other matches lead home"
	)
	result.queue_free()
	await tree.process_frame


func _outcome(state: MatchState, next: CardMatchResult.Next, hint: bool) -> CardMatchResult.Outcome:
	var outcome := CardMatchResult.Outcome.new()
	outcome.state = state
	outcome.next = next
	outcome.rules_hint = hint
	return outcome
