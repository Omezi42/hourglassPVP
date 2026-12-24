class_name CardMatchTutorial
extends Control
## 誘導対局の進行そのもの(GameDesign.md 18章)。**両者の手をすべて決めた台本**
## (`TutorialScriptData`)を先頭から順に指させる。プレイヤーの手はここが答える
## 「関門」(`gate_*()`)だけを通し、CPUの手は `TutorialCpuStrategy` が `cpu_action()`
## 経由でここへ問い合わせる。台本の内容そのもの(deck/steps)はここへ書かず
## `resources/tutorial/tutorial_script.tres` だけを直せば済むようにする。
##
## **話すのはマスコットのすなえる**(GameDesign.md 18章)。指示の文だけだと
## 話者がおらず、画面が一方的に命令しているように読めるため。指示の文は短く保つこと。
##
## **プレイヤーは指示された1か所しか押せない**。`gate_*()` が偽を返す操作は
## `CardMatchTouch`/`CardMatchMulligan`/`CardMatchScreen` 側で何も起きずに終わる。
## メニューからの投了・ホームへ戻る導線はどの関門も塞がない。
##
## **段階を終えたときの説明は時間で消さない。**「つぎへ」を押すまで残す。読む速さは人により、
## 1秒足らずでは読み切れない(GameDesign.md 18章)。

## 読み終えてCPUが指してよくなった(`cpu_waiting()` が偽へ戻った)。
signal cpu_resumed

## CPUが指す前に、すなえるの予告を読み切れるだけ待つ(GameDesign.md 18章)。文の長さに比例させる。
const READ_SECONDS_BASE := 0.3
const READ_SECONDS_PER_CHAR := 0.03
## CPUの台本を指し終えてからターンを返すまでの間。最後の手の結果を見届けさせる。
const CPU_HANDOFF_SECONDS := 0.4
## 準備と4手番(GameDesign.md 18章)。
const LAST_STAGE := TutorialVoice.STAGES - 1
## 台本で相手が使うくぼみの数。残りは、すなえるの言葉の後ろに並ばないよう平らにしておく。
const FOE_PITS := 2
## 相手の札が開く横の位置(横 / 縦)。すなえるの言葉に掛からない、左のくぼみの上。
const REVEAL_X := Vector2(356.0, 126.0)
## 自分の駒が「戦闘ではなくターン終了の砂落ち」で割れた初回に1度だけ出す補足
## (GameDesign.md 18章)。
const CALLOUT_OWN_UNIT_DIED_TO_SAND := "体力が0になると割れちゃうよ。反転すれば長生きできるんだ"

## 結果の画面が、次の一歩を選ぶために読む(`CardMatchFinale`)。
var ran_this_match := false

var _state: MatchState
var _my_side := MatchState.Side.A
var _screen: Control
var _steps: Array = []
var _index := 0
## `_steps` の各手の手順番号(自動で進む手は直前の手順へ含める)。ファネル・スキップの記録に使う。
var _funnel_of: Array[int] = []
## 台本の手を盤面へ結びつける(`watch()` から)。
var _moves: TutorialMoves
## 台本の「置いた駒」を後の手から参照するための表(参照名 → CardInstance)。
var _refs: Dictionary = {}
## 台本を読み込んでいる間(マリガンの選択を塞ぐ範囲)。`visible`(すなえるがいる)より広い——
## マリガン画面は、すなえるが出る前から関門を効かせる必要がある。
var _active := false

var _voice := TutorialVoice.new()
var _marks := TutorialMarks.new()
var _showing_done := false
## 段階を終えたときの一言へ差し込む、いま自分の盤面で起きた実際の数値
## (GameDesign.md 18章)。一般論より目の前の駒と結びついた説明のほうが速く入る。
var _fact := ""
## 攻撃の最中かどうか。`attack_performed` はダメージの解決より前に出るため、
## 実際に削れた量は後から届く `unit_damaged` / `hp_changed` で数える。
var _counting_attack := false
var _dealt := 0
var _taken := 0
var _face_damage := 0
var _foe_hp := 0

var _callout_active := ""
var _callout_shown := false
## 直前に砂が落ちきった(ターン終了の1粒)枠。**戦闘によるダメージ死とは別経路**。
var _tick_pending: Dictionary = {}
## 画面の左下の「スキップ」。縦ではメニューの中へ移す。
var _skip: TutorialSkip
var _portrait := false
## まだ言っていない言葉がある。攻撃や設置の演出が落ち着いてから話す。
var _due := false
## 勝って終えたときの一言。結果の画面が出そろってから話す。
var _closing := ""
## 示す場所の計算。対局が始まる(`watch()`)まで無い。
var _focus: TutorialFocus


func _init(screen: Control) -> void:
	_screen = screen
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	_skip = TutorialSkip.new(screen, _funnel_number)
	add_child(_marks)
	add_child(_voice)
	add_child(_skip)
	_voice.next_pressed.connect(_on_next_pressed)


## 向きに合わせて置き直す(`CardMatchArrange`)。縦のスキップはメニューの中へ移す(GameDesign.md 18章)。
func apply_layout(layout: CardMatchLayout) -> void:
	_portrait = layout.portrait
	for part: Control in [self, _marks, _voice]:
		part.size = layout.screen_size
	_marks.grains = _screen._stage.tools.grains
	if _marks.ground.get_parent() == null:
		_screen._stage.floor_layer.add_child(_marks.ground)
	_skip.visible = _active and not _portrait
	_voice.go(_place_now(), _portrait, true)


func _place_now() -> TutorialVoice.Place:
	if not _closing.is_empty():
		return TutorialVoice.Place.RESULT
	if _screen.state != null and _screen.state.mulligan_pending:
		return TutorialVoice.Place.MULLIGAN
	return TutorialVoice.Place.BOARD


## 相手の札が開く場所。
func reveal_center(usual: Vector2) -> Vector2:
	if not _active:
		return usual
	return Vector2(REVEAL_X.y if _portrait else REVEAL_X.x, usual.y)


## 相手の使わないくぼみを平らにする・戻す。
func _level_pits(level: bool) -> void:
	for i in range(FOE_PITS, MatchState.BOARD_SIZE):
		_screen._foe_slots[i].feet.layer.modulate.a = 0.0 if level else 1.0


## メニューの「スキップ」から(縦)。横の「スキップ」と同じく確かめてから抜ける。
func request_skip() -> void:
	_skip.request()


## 台本を読み込む。**マリガンの選択より前に呼ぶ**——`gate_mulligan_pick()` は
## `_active` だけを見るため、これを呼んでからでないと引き直しを塞げない。
func load_script(script: TutorialScriptData) -> void:
	_steps = script.steps
	_funnel_of = script.funnel_numbers()
	_index = 0
	_refs.clear()
	_active = true
	ran_this_match = true


## 対局が始まったところから見張り始める。
func watch(screen: Control, state: MatchState, my_side: int) -> void:
	_screen = screen
	_state = state
	_my_side = my_side
	_showing_done = false
	_callout_active = ""
	_callout_shown = false
	_tick_pending = {}
	_moves = TutorialMoves.new(state, my_side, _refs)
	_focus = TutorialFocus.new(screen, state, my_side, _moves.slot_of)
	state.unit_played.connect(_on_unit_played)
	state.attack_performed.connect(_on_attack_performed)
	state.unit_flipped.connect(_on_unit_flipped)
	state.flip_right_used.connect(_on_flip_right_used)
	state.turn_started.connect(_on_turn_started)
	state.mulligan_finished.connect(_on_mulligan_finished)
	state.unit_damaged.connect(_on_unit_damaged)
	state.hp_changed.connect(_on_hp_changed)
	state.unit_ticked.connect(
		func(side: int, slot: int) -> void: _tick_pending["%d:%d" % [side, slot]] = true
	)
	state.unit_destroyed.connect(_on_unit_destroyed)
	state.match_ended.connect(func(_winner: int) -> void: _finish())
	_closing = ""
	_level_pits(true)
	_voice.go(_place_now(), _portrait, true)
	_skip.visible = not _portrait
	visible = true
	_enter_step()


## 新しい対局へ入る前の後始末(GameDesign.md 18章)。
func reset_for_new_match() -> void:
	visible = false
	if _active or ran_this_match:
		_level_pits(false)
	_active = false
	ran_this_match = false
	_closing = ""
	_steps = []
	_funnel_of = []
	_index = 0
	_refs.clear()


## CPUの手番。台本の現在の手が `side` のものであれば `MatchAction` の形で返す。
## 一致しなければ空を返し、呼び出し側(`TutorialCpuStrategy`)がターン終了で埋める。
func cpu_action(side: int) -> Dictionary:
	var step := _current_step()
	if step.is_empty() or _moves == null or _moves.side_for(str(step.get("side", ""))) != side:
		return {}
	return _moves.cpu_action(side, step)


# --- 関門(GameDesign.md 18章) -------------------------------------------
# 通常の対局(`_active == false`)では常にtrueを返す。判定の中身は `TutorialMoves`。


func gate_hand_select(index: int) -> bool:
	return not _active or _moves.allows_hand_select(_current_step(), index)


## 手札を選ばずに自分の駒を選ぶ操作(攻撃/反転の手を始める)。
func gate_board_select(slot: int) -> bool:
	return not _active or _moves.allows_board_select(_current_step(), slot)


func gate_flip_confirm() -> bool:
	return not _active or TutorialMoves.is_step(_current_step(), "a", "flip")


## target_slot が -1 なら本体。
func gate_attack_target(target_slot: int) -> bool:
	return not _active or _moves.allows_attack_target(_current_step(), target_slot)


func gate_flip_right_begin() -> bool:
	if not _active:
		return true
	var allowed := TutorialMoves.is_step(_current_step(), "a", "flip_right")
	if allowed:
		FunnelService.reach(FunnelService.tutorial_armed(_funnel_number()))
	return allowed


func gate_flip_right_target(target_side: int, slot: int) -> bool:
	return not _active or _moves.allows_flip_right_target(_current_step(), target_side, slot)


func gate_end_turn() -> bool:
	return not _active or TutorialMoves.is_step(_current_step(), "a", "end_turn")


## マリガンは札を選べず「このままで開始」だけを受け付ける(GameDesign.md 18章)。
func gate_mulligan_pick() -> bool:
	return not _active


# --- 台本の進行 -----------------------------------------------------------


func _current_step() -> Dictionary:
	return _steps[_index] if _index >= 0 and _index < _steps.size() else {}


## いまの手の手順番号。自動で進む手は直前の手順の番号のまま。
func _funnel_number() -> int:
	return _funnel_of[_index] if _index >= 0 and _index < _funnel_of.size() else _index


## 台本の1手が実際に起きた。CPU/マリガンの手はそのまま次へ、プレイヤーの手は
## 「終えたときの説明」を出して「つぎへ」を待つ。
func _complete_current_step() -> void:
	if _state != null and _state.is_match_over():
		_finish()
		return
	var step := _current_step()
	if step.is_empty():
		return
	_voice.figure.cheer()
	var kind := str(step.get("kind", ""))
	if kind == "mulligan":
		_voice.go(TutorialVoice.Place.BOARD, _portrait)
	# 一度説明したことは繰り返さない。説明の無い手は終えたらすぐ次の指示へ進む(GameDesign.md 18章)。
	if (
		str(step.get("side", "")) == "b"
		or kind == "mulligan"
		or str(step.get("done", "")).is_empty()
	):
		_index += 1
		_enter_step()
		return
	FunnelService.reach(FunnelService.tutorial_done(_funnel_number()))
	_fact = TutorialFacts.for_step(step, _refs)
	_showing_done = true
	if kind == "attack":
		_begin_attack_count()
	_refresh()


func _enter_step() -> void:
	if _state != null and _state.is_match_over():
		_finish()
		return
	if _index >= _steps.size():
		_finish()
		return
	var step := _current_step()
	_showing_done = str(step.get("side", "")) == "info"
	_fact = ""
	_counting_attack = false
	_refresh()
	if not _is_auto(step):
		FunnelService.reach(FunnelService.tutorial_step(_funnel_number()))
	elif str(step.get("side", "")) == "a":
		_auto_end_turn.call_deferred(_index)


## 前の手順の続きとして自動で進む手(GameDesign.md 18章)。手順としては数えない。
func _is_auto(step: Dictionary) -> bool:
	return bool(step.get("auto", false))


## 自動のターン終了。読み終えたあと(「つぎへ」)で呼ばれ、CPUの手番へ進める。
func _auto_end_turn(at_index: int) -> void:
	if not _active or _index != at_index or _state.is_match_over():
		return
	if _state.current_turn == _my_side:
		_screen.selection.clear()
		_screen._perform(MatchAction.end_turn(_my_side))


## 対局が終わった。台本の最後まで進めて勝ったときは、結果の画面が出そろったところで
## すなえるが締めの一言を話す(GameDesign.md 18章)。それ以外(投了など)は何も言わない。
func _finish() -> void:
	if not _active:
		return
	var won := _state != null and _state.winner == _my_side
	UiState.mark_tutorial_done()
	_active = false
	visible = false
	if not won:
		return
	# 台本は勝ちで終わるため、投了で閉じた人は「終えた」に数えない(GameDesign.md 22章)。
	FunnelService.reach(FunnelService.TUTORIAL_CLEAR)
	_closing = str(_current_step().get("done", ""))
	_index = _steps.size()
	_callout_active = ""
	_showing_done = false
	var settled: Signal = _screen._result.settled
	if not settled.is_connected(_say_closing):
		settled.connect(_say_closing, CONNECT_ONE_SHOT)


func _say_closing() -> void:
	if _closing.is_empty():
		return
	get_parent().move_child(self, -1)
	_skip.visible = false
	_voice.go(TutorialVoice.Place.RESULT, _portrait, true)
	visible = true
	_voice.say(_closing, false)
	_voice.figure.cheer()


func _on_next_pressed() -> void:
	if not _callout_active.is_empty():
		_callout_active = ""
		_refresh()
	elif _showing_done:
		_index += 1
		_enter_step()
	if not cpu_waiting() and _state != null and _state.current_turn != _my_side:
		cpu_resumed.emit()


## 説明・補足を読んでいる間はCPUを待たせる。待たずに指すと、台本がまだプレイヤーの手を
## 指している間にCPUが「指す手が無い」と見てターンを終えてしまい、台本が止まる。
func cpu_waiting() -> bool:
	return _active and (_showing_done or not _callout_active.is_empty())


## CPUが次に指すまでの間。誘導対局の間は、すなえるが言うCPUの手の予告を読み切れる長さにする。
func cpu_delay(base: float) -> float:
	if not _active:
		return base
	var step := _current_step()
	if str(step.get("side", "")) != "b":
		return CPU_HANDOFF_SECONDS
	return READ_SECONDS_BASE + READ_SECONDS_PER_CHAR * str(step.get("wait_text", "")).length()


# --- MatchStateの信号 -----------------------------------------------------


func _on_unit_played(side: int, slot: int) -> void:
	var unit := _moves.played_unit(_current_step(), side, slot)
	if unit == null:
		return
	var ref := str(_current_step().get("ref", ""))
	if not ref.is_empty():
		_refs[ref] = unit
	_complete_current_step()


func _on_attack_performed(side: int, slot: int, target_slot: int) -> void:
	if _moves.matches_attack(_current_step(), side, slot, target_slot):
		_complete_current_step()


func _on_unit_flipped(side: int, slot: int) -> void:
	if _moves.matches_flip(_current_step(), side, slot):
		_complete_current_step()


func _on_flip_right_used(actor_side: int, target_side: int, slot: int) -> void:
	if _moves.matches_flip_right(_current_step(), actor_side, target_side, slot):
		_complete_current_step()


func _on_turn_started(side: int) -> void:
	_tick_pending.clear()
	var step := _current_step()
	if step.is_empty() or str(step.get("kind", "")) != "end_turn":
		return
	if _moves.side_for(str(step.get("side", ""))) == MatchState.other_side(side):
		_complete_current_step()


func _on_mulligan_finished() -> void:
	var step := _current_step()
	if not step.is_empty() and str(step.get("kind", "")) == "mulligan":
		_complete_current_step()


func _begin_attack_count() -> void:
	_counting_attack = true
	_dealt = 0
	_taken = 0
	_face_damage = 0
	_foe_hp = int(_state.hp[MatchState.other_side(_my_side)])


func _on_unit_damaged(side: int, _slot: int, amount: int) -> void:
	if not _counting_attack:
		return
	if side == _my_side:
		_taken += amount
	else:
		_dealt += amount
	_update_attack_fact()


func _on_hp_changed(side: int, new_hp: int) -> void:
	if not _counting_attack or side == _my_side:
		return
	_face_damage += maxi(_foe_hp - new_hp, 0)
	_foe_hp = new_hp
	_update_attack_fact()


## 相打ちの結果を書き直す。**攻撃はおたがいさま**であることを、自分が受けた量を
## 数字で見せて伝える(GameDesign.md 18章)。
func _update_attack_fact() -> void:
	if _face_damage > 0 and _dealt == 0:
		_fact = "相手のHPへ%dダメージ！" % _face_damage
	elif _dealt > 0 or _taken > 0:
		_fact = "相手に%dダメージ、こっちも%d削れたよ。" % [_dealt, _taken]
	_refresh()


## 自分の駒が「戦闘ではなくターン終了の砂落ち」で割れた初回(GameDesign.md 18章)。
func _on_unit_destroyed(side: int, slot: int, _card: CardData) -> void:
	var key := "%d:%d" % [side, slot]
	if side == _my_side and _tick_pending.get(key, false) and not _callout_shown:
		_callout_shown = true
		_callout_active = CALLOUT_OWN_UNIT_DIED_TO_SAND
		visible = true
		_refresh()
	_tick_pending.erase(key)


# --- 見た目 -----------------------------------------------------------


func _process(_delta: float) -> void:
	if not visible or _focus == null:
		return
	if _due and not _screen.strike_busy() and not _screen.effects.placing():
		_due = false
		_marks.restart()
		_speak()
	var actions := _action_spots()
	var pressing := not actions.is_empty()
	var way := PackedVector2Array()
	if pressing and _state.current_turn == _my_side:
		way = _focus.way(_current_step())
	_marks.show_spots(actions, _number_spots(), way)
	_voice.figure.look_at_spot(actions[0].center if pressing else Vector2.INF)


func _refresh() -> void:
	_due = true


func _speak() -> void:
	if not _callout_active.is_empty():
		_voice.say(_callout_active, true)
		return
	var step := _current_step()
	if step.is_empty():
		return
	_voice.set_stage(int(step.get("stage", LAST_STAGE)))
	match str(step.get("side", "")):
		"b":
			_voice.say(str(step.get("wait_text", "")), false)
		"info":
			_voice.say(str(step.get("text", "")), true)
		_:
			if _is_auto(step):
				_voice.say(_voice.text, false)
			elif _showing_done:
				var done := str(step.get("done", ""))
				_voice.say(done if _fact.is_empty() else _fact + "\n" + done, true)
			else:
				_voice.say(str(step.get("text", "")), false)


## いま押す所。**説明を読んでいる間(「つぎへ」が出ている間)と、指が札や駒を運んでいる間は示さない**。
func _action_spots() -> Array[TutorialFocus.Spot]:
	var step := _current_step()
	if _due or _showing_done or not _callout_active.is_empty() or _state.is_match_over():
		return []
	if str(step.get("side", "")) != "a" or _is_auto(step) or _state.current_turn != _my_side:
		return []
	if _screen._gesture.holding():
		return []
	return _focus.action_spots(step)


## 話題にしている数字は、手を終えた説明か、読むだけの段のときだけ示す。
func _number_spots() -> Array[TutorialFocus.Spot]:
	var step := _current_step()
	if _due or not _callout_active.is_empty() or step.is_empty():
		return []
	if str(step.get("side", "")) != "info" and not _showing_done:
		return []
	return _focus.number_spots(step)
