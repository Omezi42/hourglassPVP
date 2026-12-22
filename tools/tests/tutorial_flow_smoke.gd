extends SceneTree
## 誘導対局の通し確認(GameDesign.md 18章)。対局画面・帯・台本用のCPUを実際に動かし、**輪郭が囲んでいる場所だけを
## 押し続けて**3つの盤面に勝てるかを、横と縦の両方で見る。`tutorial_script_tests.gd` は台本の手を `MatchState` へ
## 直接当てるため、輪郭と押せる場所のずれや、進行役どうしの噛み合わせはここでしか拾えない。
## `scripts/ui/` を読むため `run_tests.gd` とは別に `tools/check.sh` から起動する。

const POLL_SECONDS := 0.1
const MAX_POLLS := 600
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
	for i in MAX_POLLS:
		await create_timer(POLL_SECONDS).timeout
		if s._result.visible:
			failure = _check_ending(s, t)
			break
		if not t._skip.is_visible_in_tree():
			failure = "skip button missing"
			break
		if s.strike_busy():
			continue
		if t.telling():
			_click(stage, s.size * TAP_ANYWHERE)
		elif t._phase == CardMatchTutorial.Phase.ASK and str(t.current_step()["side"]) == "a":
			var rects := t._focus.action_rects(t.current_step())
			if rects.is_empty():
				failure = "nothing is ringed"
				break
			_click(stage, rects[0].get_center())
	if failure == "stuck":
		failure = "stuck at step %d %s" % [t._index, t.current_step()]
	stage.queue_free()
	return failure


func _check_ending(s: CardMatchScreen, t: CardMatchTutorial) -> String:
	if s.state.winner != s.my_side:
		return "lost"
	if t._band.won_count != t._band.board_count:
		return "boards left"
	if t._band.plain_text() != _plain(str(t.current_step()["done"])):
		return "no closing line"
	# 抜けたら、隠していた部品が戻っていること。
	s.abandon_match()
	if not s._own_bar.visible or not s._hand_panel.visible or s._foe_bar.hp_only:
		return "parts stay hidden after leaving"
	return ""


func _plain(text: String) -> String:
	return text.replace("[", "").replace("]", "")


func _click(stage: SubViewport, at: Vector2) -> void:
	for pressed: bool in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = pressed
		event.position = at
		event.global_position = at
		stage.push_input(event, true)
