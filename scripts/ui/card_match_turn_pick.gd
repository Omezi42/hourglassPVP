class_name CardMatchTurnPick
extends RefCounted
## ターン終了を押した後、落砂で1体を選ぶ駒の対象を左から順に聞く(GameDesign.md 9章「ターン終了の前に選ぶ」)。
## 何を聞いているかは `CardMatchSelection.TURN_END` が持ち、ここは選んだ結果と、前のターンに選んだ相手を持つ。

var _screen: Control
var _link: CardAllyLink
## 枠ごとに選んだ対象(`TurnEndPicks`)。
var _picks: Array = []
## まだ聞いていない駒の枠。先頭がいま聞いている駒。
var _queue: Array[int] = []
## 最初から選んである相手の枠。
var _chosen := TurnEndPicks.NONE
## いま指している相手の枠。
var _pointed := TurnEndPicks.NONE
## 効果を持つ駒 → 前のターンに選んだ駒(どちらも `CardInstance`)。
var _last := {}


func _init(screen: Control) -> void:
	_screen = screen
	_link = CardAllyLink.new()
	screen.add_child(_link)
	screen.move_child(_link, screen._flip_beam.get_index() + 1)


## 対局が変わった。
func forget() -> void:
	_last.clear()
	_queue.clear()


## ターン終了を押した。聞く駒がいなければそのまま終える。聞いている途中なら、選んである相手で決める。
func press_end() -> void:
	if _screen.selection.is_turn_end():
		_take_chosen()
		return
	_screen._put_all_down()
	_picks = TurnEndPicks.blank()
	_queue.clear()
	if _asks():
		_queue.assign(TurnEndPicks.pending(_screen.state, _screen.my_side))
	_next()


func has_chosen() -> bool:
	return _chosen != TurnEndPicks.NONE


## 聞いている間に枠を押した。選べる駒ならそれに決め、ほかならターン終了を取りやめる。
func press(side: int, slot: int) -> void:
	if side == _side() and slot in _candidates():
		SoundBank.play(SoundBank.Sfx.BUTTON)
		_choose(slot)
	else:
		_screen._gesture.put_back()


## 指が枠 `at`(`CardMatchGesture.slot_at()`)の上へ来た。
func point(at: Dictionary) -> void:
	var found := TurnEndPicks.NONE
	if at.get("side", -1) == _side() and at.slot in _candidates():
		found = at.slot
	if found == _pointed:
		return
	_pointed = found
	_draw_link()


## 盤面を組み直すたび(`CardMatchTargets.refresh()`)。聞いている駒の輪と、選べる駒の光と弧を出し直す。
func sync() -> void:
	_pointed = TurnEndPicks.NONE
	for view: CardView in _screen._own_slots:
		view.pinned = false
	if not _screen.selection.is_turn_end():
		_link.clear()
		return
	var asking: CardView = _screen.view_at(_screen.my_side, _screen.selection.slot)
	asking.pinned = true
	asking.pin_tag = ""
	for slot in _candidates():
		_screen.view_at(_side(), slot).selected = true
	_draw_link()
	_screen._targets.show_turn_end_forecast()


# --- 段取り ---------------------------------------------------------------


## 台本どおりに進む誘導対局と、ターン終了があきらめる手になるパズルでは聞かない。
func _asks() -> bool:
	return not _screen._tutorial.ran_this_match and not _screen._puzzle.active()


func _next() -> void:
	if _queue.is_empty():
		_finish()
		return
	_chosen = _remembered(_queue[0])
	_screen.selection.await_turn_pick(_queue[0])
	_screen.refresh()


func _finish() -> void:
	var chose := _picks.any(func(slot: int) -> bool: return slot != TurnEndPicks.NONE)
	_screen._put_all_down()
	_screen._perform(MatchAction.end_turn(_screen.my_side, _picks if chose else []))


func _choose(slot: int) -> void:
	var asking: int = _queue.pop_front()
	var state: MatchState = _screen.state
	_picks[asking] = slot
	_last[state.board[_screen.my_side][asking]] = state.board[_side()][slot]
	_next()


## 選んであるぶんを決めていく。選んだものが無い駒まで来たら、その駒が首を振って聞き直す。
func _take_chosen() -> void:
	while _screen.selection.is_turn_end():
		if not has_chosen():
			SoundBank.play(SoundBank.Sfx.BUTTON)
			RefuseShake.play_in_place(_screen.view_at(_screen.my_side, _screen.selection.slot))
			return
		_choose(_chosen)


## 前のターンに選んだ相手が、いまも選べるならその枠。
func _remembered(asking: int) -> int:
	var state: MatchState = _screen.state
	var source: CardInstance = state.board[_screen.my_side][asking]
	var before: CardInstance = _last.get(source)
	if before == null:
		return TurnEndPicks.NONE
	var side := TurnEndPicks.target_side(_screen.my_side, TurnEndPicks.choosing_effect(source))
	for slot in TurnEndPicks.candidates(state, _screen.my_side, asking):
		if state.board[side][slot] == before:
			return slot
	return TurnEndPicks.NONE


func _candidates() -> Array[int]:
	return TurnEndPicks.candidates(_screen.state, _screen.my_side, _screen.selection.slot)


func _side() -> int:
	var asking: CardInstance = _screen.state.board[_screen.my_side][_screen.selection.slot]
	return TurnEndPicks.target_side(_screen.my_side, TurnEndPicks.choosing_effect(asking))


func _draw_link() -> void:
	var goal := _pointed if _pointed != TurnEndPicks.NONE else _chosen
	if goal == TurnEndPicks.NONE:
		_link.clear()
		return
	var asking: CardView = _screen.view_at(_screen.my_side, _screen.selection.slot)
	_link.show_link(asking, _screen.view_at(_side(), goal))
