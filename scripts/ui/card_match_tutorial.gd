class_name CardMatchTutorial
extends Control
## 誘導対局の進行(GameDesign.md 18章)。決まった局面(`TutorialScriptData.boards`)を順に組み、
## 両者の手をすべて決めた台本(同 `steps`)を先頭から指させる。プレイヤーの手はここが答える
## 「関門」(`gate_*()`)だけを通し、CPUの手は `TutorialCpuStrategy` が `cpu_action()` 経由で問い合わせる。
## 台本の中身はここへ書かず、`resources/tutorial/tutorial_script.tres` だけを直せば済むようにする。
##
## 言葉(`TutorialVoice`)・印(`TutorialMarks`)・スキップ・移り変わり(`TutorialPassage`)は子の部品へ任せ、
## ここは「いつ・何を」だけを決める。

## 読み終えてCPUが指してよくなった(`cpu_waiting()` が偽へ戻った)。
signal cpu_resumed

enum Phase {
	## 誘導対局ではない。
	OFF,
	## 台本の手を待っている(プレイヤーの操作、またはCPUの手)。
	ASK,
	## 手の演出が落ち着くのを待っている。
	SETTLE,
	## 説明を読んでいる。
	TELL,
	## 盤面に勝った。体力の溝が割れきるのを待っている。
	WON,
	## 盤面を組んでいるか、次の盤面へ移っている。
	MOVE,
	## 最後の盤面まで勝ち、締めの一言を出している。
	CLOSED,
}

## 手が起きてから説明を出すまで、最短で空ける間。
const SETTLE_SECONDS := 0.5
## 説明が出た直後の押下を受けない間。操作の二度押しで、読む前に消えないように。
const TAP_GUARD_SECONDS := 0.35
## CPUが指す前に、すなえるの予告を読み切れるだけ待つ(文の長さに比例)。
const READ_SECONDS_BASE := 0.5
const READ_SECONDS_PER_CHAR := 0.05
const CPU_HANDOFF_SECONDS := 0.4

## いまの対局が誘導対局か。結果の画面・報酬・部品の出し分けが読む。盤面を抜けるまで真。
var ran_this_match := false

var _screen: Control
var _script: TutorialScriptData
var _state: MatchState
var _my_side := MatchState.Side.A
var _phase := Phase.OFF
var _stage := 0
var _index := 0
## 台本の参照名 → 駒。
var _refs: Dictionary = {}
var _moves: TutorialMoves
var _focus: TutorialFocus
## いまの `_phase` に入ってからの秒数。
var _since := 0.0
## まだ言っていない言葉がある。前の手の動きが落ち着いてから話す。
var _due := false
## `_start_board()` が画面の後始末を通っている間。自分の移り変わりまで止めないための印。
var _starting := false
## 締めの一言で最前面へ出す前の、並びの中の位置。
var _home := -1

var _portrait := false
var _voice := TutorialVoice.new()
var _marks := TutorialMarks.new()
var _skip: TutorialSkip
var _passage: TutorialPassage
## 「つぎへ」が出ている間、画面のどこを押しても進めるための透明な板。
var _tap_area := Control.new()
var _tap := PressTracker.new()


func _init(screen: Control) -> void:
	_screen = screen
	_passage = TutorialPassage.new(screen)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	_skip = TutorialSkip.new(screen, func() -> int: return _index)
	_tap_area.visible = false
	_tap_area.gui_input.connect(_on_tap_area_input)
	_voice.next_pressed.connect(advance)
	for part: Control in [_marks, _tap_area, _voice, _skip]:
		add_child(part)


func _process(delta: float) -> void:
	if not visible or _state == null:
		return
	_since += delta
	if _phase == Phase.SETTLE and _since >= SETTLE_SECONDS and _quiet():
		_tell(str(current_step().get("done", "")))
	elif _due and _quiet():
		_due = false
		_marks.restart()
		_voice.say(str(current_step().get("text", "")), _phase == Phase.TELL)
	_show_marks()


## 向きに合わせて置き直す(`CardMatchArrange`)。
func apply_layout(layout: CardMatchLayout) -> void:
	_portrait = layout.portrait
	for part: Control in [self, _marks, _tap_area, _voice, _skip]:
		part.size = layout.screen_size
	_marks.grains = _screen._stage.tools.grains
	if _marks.ground.get_parent() == null:
		_screen._stage.floor_layer.add_child(_marks.ground)
	_skip.apply_layout(layout)
	_voice.go(_place_now(), _portrait)


func _place_now() -> TutorialVoice.Place:
	if _phase == Phase.CLOSED:
		return TutorialVoice.Place.RESULT
	return TutorialVoice.Place.BOARD


## 前の手の動きが落ち着いたか。駒の動きと言葉を同時に追わせない(GameDesign.md 18章)。
func _quiet() -> bool:
	if _screen.strike_busy() or _screen.effects.placing():
		return false
	for view: CardView in _screen._foe_slots + _screen._own_slots:
		if view.motion.rising() or view.motion.turning() or view.motion.falling():
			return false
	return true


# --- 盤面の始まりと終わり -----------------------------------------------


func start() -> void:
	_script = load(TutorialScriptData.RESOURCE_PATH)
	_start_board(0)
	_voice.go(TutorialVoice.Place.BOARD, _portrait)
	_enter_step()


func _start_board(stage: int) -> void:
	var s := _screen
	_starting = true
	s._reset_for_new_match()
	_starting = false
	ran_this_match = true
	visible = true
	_skip.visible = true
	_set_phase(Phase.MOVE)
	_stage = stage
	_index = _script.first_step_of(stage)
	_voice.show_progress(stage, stage, _script.boards.size())
	s._interactive = true
	s._match_kind = CurrencyRules.MatchKind.CPU
	s.my_side = _my_side
	s._cpu = TutorialCpuStrategy.new(self)
	s._foe_bar.display_name = CardCpuDecks.FOE_NAME_PLAIN
	s._foe_bar.icon_id = UserProfileLibrary.CPU_ICON_ID
	s._foe_bar.title_id = CardCpuDecks.title_id_for(s._foe_bar.display_name)
	s._set_playmats(AccountService.playmat_id(), PlaymatLibrary.CPU_ID)
	var deck := _script.filler_deck(stage)
	s._begin_state(deck, deck, 1, false)
	_state = s.state
	StageBoard.apply(_state, _my_side, _script.boards[stage])
	# 自分の山札は空にし、手番の始めに引く札を出さない。疲労は手番の終わりに入るため、その前に勝って終わる。
	_state.deck[_my_side] = []
	var foe := MatchState.other_side(_my_side)
	_state.hp_max[foe] = _state.hp[foe]
	CardMatchReset.adopt_hp(s)
	_refs = TutorialScriptData.placed_refs(_state, _my_side)
	_moves = TutorialMoves.new(_state, _my_side, _refs)
	_focus = TutorialFocus.new(s, _state, _my_side, _moves.slot_of)
	_state.unit_played.connect(_on_unit_played)
	_state.attack_performed.connect(_on_attack_performed)
	_state.unit_flipped.connect(_on_unit_flipped)
	_state.flip_right_used.connect(_on_flip_right_used)
	_state.turn_started.connect(_on_turn_started)
	_state.match_ended.connect(_on_match_ended)
	s.refresh()


## 新しい対局へ入る前の後始末(`CardMatchReset`)。
func reset_for_new_match() -> void:
	if ran_this_match:
		TutorialParts.restore(_screen)
	ran_this_match = false
	visible = false
	_due = false
	_set_phase(Phase.OFF)
	_refs = {}
	if _starting:
		return
	_passage.stop()
	_voice.say("", false)
	if _home >= 0:
		get_parent().move_child(self, _home)
		_home = -1


## 結果の画面へ進まず、次の盤面へ続く勝ちか(`CardMatchFinale` が締め方を選ぶ)。
func continues() -> bool:
	return ran_this_match and _stage < _script.boards.size() - 1


## 途中の盤面の、体力の溝が割れきった。説明が残っていれば読ませ、無ければ次の盤面へ進む。
func on_board_closed() -> void:
	var done := str(current_step().get("done", ""))
	if done.is_empty():
		_go_on()
	else:
		_tell(done)


## 最後の盤面に勝ち、結果の画面が出そろった。その隅で締めの一言を話す(GameDesign.md 18章)。
func _close() -> void:
	if not ran_this_match or _phase != Phase.WON:
		return
	_set_phase(Phase.CLOSED)
	_skip.visible = false
	_home = get_index()
	get_parent().move_child(self, -1)
	_voice.go(TutorialVoice.Place.RESULT, _portrait)
	_voice.say(str(current_step().get("done", "")), false)
	_voice.figure.cheer()


func _move_to(stage: int) -> void:
	_set_phase(Phase.MOVE)
	_voice.hush()
	_voice.figure.cheer()
	_passage.go(_start_board.bind(stage), _enter_step)


# --- 台本の進行 ---------------------------------------------------------


func current_step() -> Dictionary:
	return _script.steps[_index] if _script != null and _index < _script.steps.size() else {}


## いまの盤面でプレイヤーが `kind` の手を使うか(`TutorialParts`)。
func uses(kind: String) -> bool:
	return _script.uses(_stage, kind)


## 始まりの局面で駒がいた枠か(`TutorialParts` が、使わないくぼみを平らにする)。
func had_unit(own: bool, slot: int) -> bool:
	return _refs.has((TutorialScriptData.OWN_REF if own else TutorialScriptData.FOE_REF) % slot)


## 説明を読んでいるか。
func telling() -> bool:
	return _phase == Phase.TELL and not _due


## 「つぎへ」。説明を読み終えて次の手へ進む。
func advance() -> void:
	if not telling():
		return
	_go_on()
	if not cpu_waiting() and _state.current_turn != _my_side:
		cpu_resumed.emit()


func _set_phase(phase: Phase) -> void:
	_phase = phase
	_since = 0.0
	_tap_area.visible = phase == Phase.TELL


func _enter_step() -> void:
	FunnelService.reach(FunnelService.tutorial_step(_index))
	_set_phase(Phase.TELL if str(current_step()["side"]) == "info" else Phase.ASK)
	_due = true


func _tell(text: String) -> void:
	FunnelService.reach(FunnelService.tutorial_done(_index))
	_set_phase(Phase.TELL)
	_marks.restart()
	_voice.say(text, true)


## 台本の1手が起きた。盤面を決めた手は、結果が出る(`on_board_closed()` / `_close()`)まで待つ。
func _complete_step() -> void:
	var step := current_step()
	_due = false
	if str(step["side"]) == "a":
		_voice.figure.cheer()
	if _index + 1 == _script.first_step_of(_stage + 1):
		_set_phase(Phase.WON)
	elif str(step.get("done", "")).is_empty():
		_go_on()
	else:
		_set_phase(Phase.SETTLE)


func _go_on() -> void:
	if _index + 1 == _script.first_step_of(_stage + 1):
		_move_to(_stage + 1)
		return
	_index += 1
	_enter_step()


# --- CPU ----------------------------------------------------------------


## CPUの手番。台本の現在の手が `side` のものであれば `MatchAction` の形で返す。
func cpu_action(side: int) -> Dictionary:
	var step := _open_step()
	if step.is_empty() or _moves.side_for(str(step["side"])) != side:
		return {}
	return _moves.cpu_action(side, step)


## 説明を読み終えるまでCPUを待たせる。待たずに指すと、台本より先に手番が終わってしまう。
func cpu_waiting() -> bool:
	return ran_this_match and _phase != Phase.ASK


## CPUが次に指すまでの間。すなえるが言うCPUの手の予告を読み切れる長さにする。
func cpu_delay(base: float) -> float:
	if not ran_this_match:
		return base
	var step := _open_step()
	if str(step.get("side", "")) != "b":
		return CPU_HANDOFF_SECONDS
	var length := TutorialVoice.plain(str(step["text"])).length()
	return READ_SECONDS_BASE + READ_SECONDS_PER_CHAR * length


# --- 関門 ---------------------------------------------------------------
# 誘導対局でなければ常に真を返す。判定の中身は `TutorialMoves`。


## 操作を受け付けている手。説明や移り変わりの間は空(どの関門も通さない)。
func _open_step() -> Dictionary:
	return current_step() if _phase == Phase.ASK else {}


func gate_hand_select(index: int) -> bool:
	return not ran_this_match or _moves.allows_hand_select(_open_step(), index)


## 手札を選ばずに自分の駒を選ぶ操作(攻撃/反転の手を始める)。
func gate_board_select(slot: int) -> bool:
	return not ran_this_match or _moves.allows_board_select(_open_step(), slot)


func gate_flip_confirm() -> bool:
	return not ran_this_match or TutorialMoves.is_step(_open_step(), "a", "flip")


## target_slot が -1 なら本体。
func gate_attack_target(target_slot: int) -> bool:
	return not ran_this_match or _moves.allows_attack_target(_open_step(), target_slot)


func gate_flip_right_begin() -> bool:
	if not ran_this_match:
		return true
	var allowed := TutorialMoves.is_step(_open_step(), "a", "flip_right")
	if allowed:
		FunnelService.reach(FunnelService.tutorial_armed(_index))
	return allowed


func gate_flip_right_target(target_side: int, slot: int) -> bool:
	return not ran_this_match or _moves.allows_flip_right_target(_open_step(), target_side, slot)


func gate_end_turn() -> bool:
	return not ran_this_match or TutorialMoves.is_step(_open_step(), "a", "end_turn")


# --- MatchState の信号 --------------------------------------------------


func _on_unit_played(side: int, slot: int) -> void:
	var unit := _moves.played_unit(_open_step(), side, slot)
	if unit == null:
		return
	_refs[str(current_step().get("ref", ""))] = unit
	_complete_step()


func _on_attack_performed(side: int, slot: int, target_slot: int) -> void:
	if _moves.matches_attack(_open_step(), side, slot, target_slot):
		_complete_step()


func _on_unit_flipped(side: int, slot: int) -> void:
	if _moves.matches_flip(_open_step(), side, slot):
		_complete_step()


func _on_flip_right_used(actor_side: int, target_side: int, slot: int) -> void:
	if _moves.matches_flip_right(_open_step(), actor_side, target_side, slot):
		_complete_step()


func _on_turn_started(side: int) -> void:
	var step := _open_step()
	if str(step.get("kind", "")) != "end_turn":
		return
	if _moves.side_for(str(step["side"])) == MatchState.other_side(side):
		_complete_step()


func _on_match_ended(winner: int) -> void:
	if winner != _my_side:
		return
	_voice.show_progress(_stage, _stage + 1, _script.boards.size())
	if continues():
		return
	UiState.mark_tutorial_done()
	FunnelService.reach(FunnelService.TUTORIAL_CLEAR)
	var settled: Signal = _screen._result.settled
	if not settled.is_connected(_close):
		settled.connect(_close, CONNECT_ONE_SHOT)


# --- 見た目 -------------------------------------------------------------


func _on_tap_area_input(event: InputEvent) -> void:
	if _tap.feed(event, _tap_area.size) != PressTracker.Result.CONFIRMED:
		return
	if _since >= TAP_GUARD_SECONDS:
		advance()


## 操作を待っている間は押す所を、説明を読んでいる間は話題の数字と駒を示す。両方は同時に出さない。
## 指が札や駒を運んでいる間は示さない。
func _show_marks() -> void:
	var step := current_step()
	var actions: Array[TutorialFocus.Spot] = []
	var topics: Array[TutorialFocus.Spot] = []
	var way := PackedVector2Array()
	if _phase == Phase.TELL and not _due:
		topics = _focus.topic_spots(step)
	elif _phase == Phase.ASK and not _due and str(step["side"]) == "a":
		if not _screen._gesture.holding():
			actions = _focus.action_spots(step)
			way = _focus.way(step)
	_marks.show_spots(actions, topics, way)
	_voice.figure.look_at_spot(Vector2.INF if actions.is_empty() else actions[0].center)
