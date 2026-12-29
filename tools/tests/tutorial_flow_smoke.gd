extends SceneTree
## 誘導対局の通し確認(GameDesign.md 18章)。対局画面・すなえるの言葉・台本用のCPUを実際に動かし、**印が示す場所だけを
## 押し続けて**3つの盤面に勝てるかを、横と縦の両方で見る。`tutorial_script_tests.gd` は台本の手を `MatchState` へ
## 直接当てるため、印と押せる場所のずれや、進行役どうしの噛み合わせはここでしか拾えない。
## `scripts/ui/` を読むため `run_tests.gd` とは別に `tools/check.sh` から起動する。

const POLL_SECONDS := 0.1
const MAX_POLLS := 600
## 結果の画面が出そろい、締めの一言が出るまで。
const CLOSING_POLLS := 80
## 説明を読んでいる間に押す、部品の無い場所(画面に対する割合)。
const TAP_ANYWHERE := Vector2(0.4, 0.3)


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	for portrait: bool in [false, true]:
		var failure := await _play(portrait)
		if not failure.is_empty():
			print(
				"tutorial flow FAILED (%s): %s" % ["portrait" if portrait else "landscape", failure]
			)
			quit(1)
			return
	print("tutorial flow passed")
	quit()


## 通しで遊ぶ。うまくいけば空文字、だめなら理由を返す。
func _play(portrait: bool) -> String:
	ScreenOrientation.force_portrait_for_test(portrait)
	CardMatchLayout.choose(portrait)
	var stage := SubViewport.new()
	stage.size = ScreenOrientation.base_size()
	root.add_child(stage)
	var s := CardMatchScreen.new()
	s.anchor_right = 1.0
	s.anchor_bottom = 1.0
	stage.add_child(s)
	await create_timer(0.3).timeout
	s.start_tutorial_match()
	var t: CardMatchTutorial = s._tutorial
	var failure := "stuck"
	var judged := -1
	for i in MAX_POLLS:
		await create_timer(POLL_SECONDS).timeout
		if s.state.is_match_over() and judged < t._stage:
			judged = t._stage
			if not _logs_true_damage(s, t):
				failure = "the log counts from the wrong hp on board %d" % judged
				break
		if s._result.visible:
			failure = await _check_ending(s, t)
			break
		if not t._skip.is_visible_in_tree():
			failure = "skip button missing"
			break
		if UserProfileLibrary.get_title_display(s._foe_bar.title_id) == s._foe_bar.display_name:
			failure = "the foe's title repeats its name on board %d" % t._stage
			break
		if s.strike_busy():
			continue
		if t.telling():
			_click(stage, s.size * TAP_ANYWHERE)
		elif t._phase == CardMatchTutorial.Phase.ASK and str(t.current_step()["side"]) == "a":
			var spots := t._focus.action_spots(t.current_step())
			if spots.is_empty():
				# 札が手札の所へ着くまでは示さない。
				continue
			_click(stage, spots[0].center)
	if failure == "stuck":
		failure = "stuck at step %d %s" % [t._index, t.current_step()]
	stage.queue_free()
	return failure


## 相手のHPは盤面ごとに書き換わる。ログが24からの差をダメージとして書かず、受けた合計が始まりのHPと合うこと。
func _logs_true_damage(s: CardMatchScreen, t: CardMatchTutorial) -> bool:
	var taken := 0
	for entry: Dictionary in s._log._entries:
		if entry["kind"] == "damage" and entry["side"] != s.my_side:
			taken += int(entry["amount"])
	return taken == t._script.boards[t._stage].foe_hp


func _check_ending(s: CardMatchScreen, t: CardMatchTutorial) -> String:
	if s.state.winner != s.my_side:
		return "lost"
	if t._voice._won != t._voice._boards or t._stage != t._script.boards.size() - 1:
		return "boards left"
	if not await _hears_closing(t):
		return "no closing line"
	s.abandon_match()
	return _check_left(s)


## 抜けたら、隠していた部品も流した砂丘も戻っていること。
func _check_left(s: CardMatchScreen) -> String:
	for part: CanvasItem in [s._own_bar, s._hand, s._history, s._feed]:
		if not part.visible or part.modulate.a < 1.0:
			return "parts stay hidden after leaving"
	if s._foe_bar.hp_only or s._foe_slots[0].feet.layer.modulate.a < 1.0:
		return "the foe side stays trimmed after leaving"
	if s._stage.floor_layer.position != Vector2.ZERO or s._stage.floor_layer.modulate.a < 1.0:
		return "the floor stays shifted after leaving"
	return ""


func _hears_closing(t: CardMatchTutorial) -> bool:
	var closing := TutorialVoice.plain(str(t.current_step()["done"]))
	for i in CLOSING_POLLS:
		if t.visible and t._voice.place() == TutorialVoice.Place.RESULT:
			return t._voice.text == closing
		await create_timer(POLL_SECONDS).timeout
	return false


func _click(stage: SubViewport, at: Vector2) -> void:
	for pressed: bool in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = pressed
		event.position = at
		event.global_position = at
		stage.push_input(event, true)
