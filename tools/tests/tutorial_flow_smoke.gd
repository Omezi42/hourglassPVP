extends SceneTree
## 誘導対局の通し確認(GameDesign.md 18章)。対局画面・すなえるの言葉・台本用のCPUを実際に動かし、指示どおりに
## 指し続けて勝ちまで届くかを見る。`tutorial_script_tests.gd` は台本の手を `MatchState` へ直接当てるため、
## 説明を読んでいる間のCPUの待ちのような、進行役どうしの噛み合わせはここでしか拾えない。
## `scripts/ui/` を読むため `run_tests.gd` とは別に `tools/check.sh` から起動する。

const POLL_SECONDS := 0.1
const MAX_POLLS := 600
## 結果の画面が出そろい、締めの一言が出るまで。
const CLOSING_POLLS := 80


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var s := CardMatchScreen.new()
	s.size = Vector2(1280, 720)
	root.add_child(s)
	await create_timer(0.3).timeout
	s.start_tutorial_match()
	var t: CardMatchTutorial = s._tutorial
	var st: MatchState = s.state
	# 画面の左下に固定の「スキップ」(GameDesign.md 18章)が出ていること。
	if t._skip == null or not t._skip.is_visible_in_tree():
		print("tutorial flow FAILED: skip button missing")
		quit(1)
		return
	for i in MAX_POLLS:
		await create_timer(POLL_SECONDS).timeout
		if st.is_match_over():
			if st.hp[s.my_side] <= 0:
				print("tutorial flow FAILED: lost")
			elif not _logs_first_blow(s):
				print("tutorial flow FAILED: the log counts from the wrong hp")
			elif not await _hears_closing(t):
				print("tutorial flow FAILED: no closing line")
			else:
				print("tutorial flow passed")
			quit()
			return
		if t._showing_done or not t._callout_active.is_empty():
			t._on_next_pressed()
		elif st.mulligan_pending:
			s._mulligan._on_confirm_pressed()
		elif (
			st.current_turn == s.my_side
			and str(t._current_step().get("side", "")) == "a"
			and not t._is_auto(t._current_step())
		):
			var a := TutorialMoves.new(st, s.my_side, t._refs).cpu_action(
				s.my_side, t._current_step()
			)
			if a.is_empty():
				continue
			s._perform(a)
	print("tutorial flow FAILED: stuck at step ", t._index, " ", t._current_step())
	quit(1)


## 相手の体力は5から始まる。ログが24からの差を1手目のダメージとして書いていないこと。
func _logs_first_blow(s: CardMatchScreen) -> bool:
	for entry: Dictionary in s._log._entries:
		if entry["kind"] == "damage" and entry["side"] != s.my_side:
			return entry["amount"] == 1
	return false


func _hears_closing(t: CardMatchTutorial) -> bool:
	for i in CLOSING_POLLS:
		if t.visible and t._voice.place() == TutorialVoice.Place.RESULT:
			return not t._voice.text.is_empty()
		await create_timer(POLL_SECONDS).timeout
	return false
