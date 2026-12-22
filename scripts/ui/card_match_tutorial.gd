class_name CardMatchTutorial
extends Control
## 誘導対局の進行(GameDesign.md 18章)。決まった局面(`TutorialScriptData.boards`)を順に組み、
## 両者の手をすべて決めた台本(同 `steps`)を先頭から指させる。プレイヤーの手はここが答える
## 「関門」(`gate_*()`)だけを通し、CPUの手は `TutorialCpuStrategy` が `cpu_action()` 経由で問い合わせる。
## 台本の中身はここへ書かず、`resources/tutorial/tutorial_script.tres` だけを直せば済むようにする。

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
	## 盤面に勝った。器が砕けきるのを待っている。
	WON,
	## 次の盤面へ暗転している。
	MOVE,
	## 最後の盤面まで勝ち、締めの一言を出している。
	CLOSED,
}

## いま触るものを囲む輪郭。手は塞がず、視線だけを誘導する。
const FOCUS_COLOR := UiPalette.SELECT
const FOCUS_ALPHA := 0.8
const FOCUS_PERIOD := 1.2
const FOCUS_GAP := 2.0
const FOCUS_GROW := 5.0
const FOCUS_WIDTH := 2.5
const FOCUS_RINGS := 2
## 説明で話題にしている数字の光。輪郭とは色を分け、押す場所と読む場所を取り違えさせない。
const TOPIC_COLOR := UiPalette.SAND_HI
const TOPIC_ALPHA := 0.85
## 手が起きてから説明を出すまで、最短で空ける間。
const SETTLE_SECONDS := 0.5
## 説明が出た直後の押下を受けない間。操作の二度押しで、読む前に消えないように。
const TAP_GUARD_SECONDS := 0.35
## CPUが指す前に、帯の文を読み切れるだけ待つ(文の長さに比例)。
const READ_SECONDS_BASE := 0.5
const READ_SECONDS_PER_CHAR := 0.05
const CPU_HANDOFF_SECONDS := 0.4
## 次の盤面への暗転。
const COVER_SECONDS := 0.2
const REVEAL_SECONDS := 0.3
## 締めの一言の帯と結果パネルの間隔。
const CLOSING_GAP := 14.0

## いまの対局が誘導対局か。結果パネル・報酬・部品の出し分けが読む。盤面を抜けるまで真。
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
## いまの `_phase` に入ってからの秒数と、輪郭の脈の秒数。
var _since := 0.0
var _elapsed := 0.0
## `_start_board()` が画面の後始末を通っている間。自分の暗転まで止めないための印。
var _starting := false

var _band: TutorialBand
var _skip: TutorialSkip
## 「つぎへ」が出ている間、画面のどこを押しても進めるための透明な板。
var _tap_area: Control
var _tap := PressTracker.new()
## 輪郭と数字の光。帯に欠けないよう、帯より手前へ描く。
var _rings: Control
var _cover: ColorRect
var _cover_tween: Tween


func _init(screen: Control) -> void:
	_screen = screen


func _ready() -> void:
	visible = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tap_area = Control.new()
	_tap_area.visible = false
	_tap_area.gui_input.connect(_on_tap_area_input)
	add_child(_tap_area)
	_band = TutorialBand.new()
	_band.next_pressed.connect(advance)
	add_child(_band)
	_skip = TutorialSkip.new(_screen, func() -> int: return _index)
	add_child(_skip)
	_rings = Control.new()
	_rings.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rings.draw.connect(_draw_rings)
	add_child(_rings)
	_cover = ColorRect.new()
	_cover.color = Color.BLACK
	_cover.visible = false
	add_child(_cover)


func _process(delta: float) -> void:
	if not visible:
		return
	_since += delta
	_elapsed += delta
	if _phase == Phase.SETTLE and _since >= SETTLE_SECONDS and not _screen.strike_busy():
		_tell(str(current_step().get("done", "")))
	_rings.queue_redraw()


## 向きに合わせて置き直す(`CardMatchArrange`)。
func apply_layout(layout: CardMatchLayout) -> void:
	size = layout.screen_size
	_tap_area.size = layout.screen_size
	_rings.size = layout.screen_size
	_cover.size = layout.screen_size
	_band.apply_layout(layout)
	_skip.apply_layout(layout)
	if _phase == Phase.CLOSED:
		_place_closing()


# --- 盤面の始まりと終わり -----------------------------------------------


func start() -> void:
	_script = load(TutorialScriptData.RESOURCE_PATH)
	_band.board_count = _script.boards.size()
	_band.won_count = 0
	_start_board(0)


func _start_board(stage: int) -> void:
	var s := _screen
	_starting = true
	s._reset_for_new_match()
	_starting = false
	ran_this_match = true
	visible = true
	_skip.visible = true
	_stage = stage
	_index = _script.first_step_of(stage)
	s._interactive = true
	s._match_kind = CurrencyRules.MatchKind.CPU
	s.my_side = _my_side
	s._cpu = TutorialCpuStrategy.new(self)
	s._foe_bar.display_name = "CPU"
	s._foe_bar.icon_id = UserProfileLibrary.CPU_ICON_ID
	s._foe_bar.title_id = UserProfileLibrary.CPU_TITLE_ID
	s._set_playmats(AccountService.playmat_id(), PlaymatLibrary.CPU_ID)
	var deck := _script.filler_deck(stage)
	s._begin_state(deck, deck, 1, false)
	_state = s.state
	StageBoard.apply(_state, _my_side, _script.boards[stage])
	# 自分の山札は空にし、手番の始めに引く札を出さない。疲労は手番の終わりに入るため、その前に勝って終わる。
	_state.deck[_my_side] = []
	var foe := MatchState.other_side(_my_side)
	_state.hp_max[foe] = _state.hp[foe]
	# 帯は `_begin_state()` で一度24を出している。戻してから出し直し、差を被弾の演出にしない。
	s._foe_bar.reset()
	_refs = TutorialScriptData.placed_refs(_state, _my_side)
	_moves = TutorialMoves.new(_state, _my_side, _refs)
	_focus = TutorialFocus.new(s, _state, _my_side, _moves.slot_of)
	_state.unit_played.connect(_on_unit_played)
	_state.attack_performed.connect(_on_attack_performed)
	_state.unit_flipped.connect(_on_unit_flipped)
	_state.flip_right_used.connect(_on_flip_right_used)
	_state.turn_started.connect(_on_turn_started)
	_state.match_ended.connect(_on_match_ended)
	_preselect()
	_enter_step()
	s.refresh()


## 最初の盤面だけ、反転する駒を選んだ状態で始める(最初に押す場所を「反転」の1つにするため)。
func _preselect() -> void:
	var step := current_step()
	if _index == 0 and TutorialMoves.is_step(step, "a", "flip"):
		_screen.selection.select_board(_moves.slot_of(_my_side, str(step["actor_ref"])))


## 新しい対局へ入る前の後始末(`CardMatchReset`)。
func reset_for_new_match() -> void:
	if ran_this_match:
		TutorialParts.restore(_screen)
	ran_this_match = false
	visible = false
	_tap_area.visible = false
	_phase = Phase.OFF
	_refs = {}
	if not _starting:
		_cover.visible = false
		if _cover_tween != null and _cover_tween.is_valid():
			_cover_tween.kill()


## 結果パネルへ進まず、次の盤面へ続く勝ちか(`CardMatchFinale` が締め方を選ぶ)。
func continues() -> bool:
	return ran_this_match and _stage < _script.boards.size() - 1


## 器が砕けきった。続きの盤面があれば説明か次の盤面へ、最後なら締めの一言へ進む。
func on_board_closed() -> void:
	var done := str(current_step().get("done", ""))
	if not continues():
		_set_phase(Phase.CLOSED)
		_skip.visible = false
		_band.say(done, false)
		_band.cheer()
		get_parent().move_child(self, -1)
		_place_closing()
	elif done.is_empty():
		_go_on()
	else:
		_tell(done)


## 締めの一言は結果パネルのすぐ下へ置く。
func _place_closing() -> void:
	var top: float = _screen._result.panel_bottom() + CLOSING_GAP + _band.head_overhang()
	_band.position.y = maxf(_band.position.y, top)
	_band.position.x = (size.x - _band.size.x * _band.scale.x) * 0.5


func _move_to(stage: int) -> void:
	_set_phase(Phase.MOVE)
	_cover.modulate.a = 0.0
	_cover.visible = true
	_cover_tween = create_tween()
	_cover_tween.tween_property(_cover, "modulate:a", 1.0, COVER_SECONDS)
	_cover_tween.tween_callback(_start_board.bind(stage))
	_cover_tween.tween_property(_cover, "modulate:a", 0.0, REVEAL_SECONDS)
	_cover_tween.tween_callback(_cover.hide)


# --- 台本の進行 ---------------------------------------------------------


func current_step() -> Dictionary:
	return _script.steps[_index] if _script != null and _index < _script.steps.size() else {}


## いまの盤面でプレイヤーが `kind` の手を使うか(`TutorialParts`)。
func uses(kind: String) -> bool:
	return _script.uses(_stage, kind)


## 説明を読んでいるか。
func telling() -> bool:
	return _phase == Phase.TELL


## 「つぎへ」。説明を読み終えて次の手へ進む。
func advance() -> void:
	if _phase != Phase.TELL:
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
	var step := current_step()
	if str(step["side"]) == "info":
		_set_phase(Phase.TELL)
		_band.say(str(step["text"]), true)
		return
	_set_phase(Phase.ASK)
	_band.say(str(step["text"]), false)


func _tell(text: String) -> void:
	FunnelService.reach(FunnelService.tutorial_done(_index))
	_set_phase(Phase.TELL)
	_band.say(text, true)


## 台本の1手が起きた。盤面を決めた手は、器が砕けきる(`on_board_closed()`)まで待つ。
func _complete_step() -> void:
	var step := current_step()
	if str(step["side"]) == "a":
		_band.cheer()
	if _index + 1 == _script.first_step_of(_stage + 1):
		_set_phase(Phase.WON)
	elif str(step.get("done", "")).is_empty():
		_go_on()
	else:
		_set_phase(Phase.SETTLE)


func _go_on() -> void:
	_index += 1
	if int(current_step().get("stage", _stage)) != _stage:
		_move_to(_stage + 1)
	else:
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


## CPUが次に指すまでの間。帯に出ているCPUの手の予告を読み切れる長さにする。
func cpu_delay(base: float) -> float:
	if not ran_this_match:
		return base
	if str(_open_step().get("side", "")) != "b":
		return CPU_HANDOFF_SECONDS
	return READ_SECONDS_BASE + READ_SECONDS_PER_CHAR * _band.plain_text().length()


# --- 関門 ---------------------------------------------------------------
# 誘導対局でなければ常に真を返す。判定の中身は `TutorialMoves`。


## 操作を受け付けている手。説明や暗転の間は空(どの関門も通さない)。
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
	_band.won_count = _stage + 1
	if not continues():
		UiState.mark_tutorial_done()
		FunnelService.reach(FunnelService.TUTORIAL_CLEAR)


# --- 見た目 -------------------------------------------------------------


func _on_tap_area_input(event: InputEvent) -> void:
	if _tap.feed(event, _tap_area.size) != PressTracker.Result.CONFIRMED:
		return
	if _since >= TAP_GUARD_SECONDS:
		advance()


## 操作を待っている間は押す場所を、説明を読んでいる間は話題の数字を囲む。両方は同時に出さない。
func _draw_rings() -> void:
	if _focus == null:
		return
	var pulse := 0.5 + 0.5 * sin(_elapsed * TAU / FOCUS_PERIOD)
	var step := current_step()
	if _phase == Phase.ASK and str(step["side"]) == "a":
		for rect in _focus.action_rects(step):
			for ring in FOCUS_RINGS:
				var spread := FOCUS_GAP + FOCUS_GROW * (ring + pulse)
				var color := Color(FOCUS_COLOR, FOCUS_ALPHA / (ring + 1.0))
				_draw_ring(rect.grow(spread), color)
	elif _phase == Phase.TELL:
		for rect in _focus.topic_rects(step):
			var color := Color(TOPIC_COLOR, TOPIC_ALPHA)
			_draw_ring(rect.grow(FOCUS_GAP + FOCUS_GROW * pulse), color)


## 画面の端に接する部品(縦の「ターン終了」)でも四辺が見えるよう、画面の内側へ収める。
func _draw_ring(rect: Rect2, color: Color) -> void:
	var inside := rect.intersection(Rect2(Vector2.ZERO, size).grow(-FOCUS_WIDTH))
	_rings.draw_rect(inside, color, false, FOCUS_WIDTH)
