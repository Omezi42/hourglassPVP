extends RefCounted
## 誘導対局の台本(`TutorialScriptData`、GameDesign.md 18章)の検証。始まりの局面を `MatchState` へ写し、
## 両者の手を先頭から当てて、すべて合法であること・要所の数値・各盤面の最後の手で相手のHPがちょうど0になることを見る。
## カードの調整で台本が崩れたら、ここで分かる。

const SIDE_A := MatchState.Side.A
const SIDE_B := MatchState.Side.B
## 手の番号 → その手のあとの駒の体力/攻撃力(GameDesign.md 18章の表)。
const EXPECTED_UNITS := {
	0: {"own2": [1, 4]},
	2: {"sand": [5, 0]},
	3: {"sand": [4, 1]},
	4: {"sand": [3, 1], "foe2": [1, 1]},
	6: {"sand": [1, 3]},
}
## 手の番号 → その手で砕ける駒。
const EXPECTED_BROKEN := {5: "foe2", 9: "foe2"}

var _assert: Callable
var _script: TutorialScriptData
var _state: MatchState
var _refs: Dictionary = {}
var _moves: TutorialMoves


func run(assert_true: Callable) -> void:
	_assert = assert_true
	_script = load(TutorialScriptData.RESOURCE_PATH)
	_test_steps_cover_boards_in_order()
	for stage in _script.boards.size():
		_test_board_is_won(stage)


func _test_steps_cover_boards_in_order() -> void:
	var stage := 0
	for i in _script.steps.size():
		var next: int = _script.steps[i]["stage"]
		_assert.call(next == stage or next == stage + 1, "step %d: boards should be in order" % i)
		stage = next
	_assert.call(stage == _script.boards.size() - 1, "every board should have steps")
	_assert.call(
		not str(_script.steps[-1].get("done", "")).is_empty(), "the last step needs a closing line"
	)


func _test_board_is_won(stage: int) -> void:
	_start_board(stage)
	for i in range(_script.first_step_of(stage), _script.first_step_of(stage + 1)):
		var step := _script.steps[i]
		if str(step["side"]) == "info":
			continue
		_assert.call(not _state.is_match_over(), "step %d: the board ended too early" % i)
		_apply_step(step, i)
		_check_units(i)
	_assert.call(_state.is_match_over(), "board %d should finish" % stage)
	_assert.call(_state.winner == SIDE_A, "board %d should be won by the player" % stage)
	_assert.call(int(_state.hp[SIDE_B]) == 0, "board %d should end at exactly 0 HP" % stage)
	_state.free()


## 対局画面の `CardMatchTutorial._start_board()` と同じ組み方。
func _start_board(stage: int) -> void:
	_state = MatchState.new()
	var deck := _script.filler_deck(stage)
	_state.start_match(deck, deck, SIDE_A, 1, MatchState.COIN_ENABLED, false)
	StageBoard.apply(_state, SIDE_A, _script.boards[stage])
	_state.deck[SIDE_A] = []
	_refs = TutorialScriptData.placed_refs(_state, SIDE_A)
	_moves = TutorialMoves.new(_state, SIDE_A, _refs)


func _apply_step(step: Dictionary, index: int) -> void:
	var side := SIDE_A if str(step["side"]) == "a" else SIDE_B
	_assert.call(_state.current_turn == side, "step %d: should be this side's turn" % index)
	var action := _moves.cpu_action(side, step)
	_assert.call(not action.is_empty(), "step %d: the move should be possible" % index)
	if action.is_empty():
		return
	_assert.call(MatchAction.apply(_state, action), "step %d: the move should be legal" % index)
	if str(step["kind"]) == "play":
		_refs[str(step["ref"])] = _state.board[side][int(action["slot"])]


func _check_units(index: int) -> void:
	for ref: String in EXPECTED_UNITS.get(index, {}):
		var unit: CardInstance = _refs[ref]
		var wants: Array = EXPECTED_UNITS[index][ref]
		_assert.call(
			unit.health == wants[0] and unit.attack == wants[1],
			"step %d: %s should be %d/%d" % [index, ref, wants[0], wants[1]]
		)
	if EXPECTED_BROKEN.has(index):
		_assert.call(
			_moves.slot_of(SIDE_B, EXPECTED_BROKEN[index]) < 0,
			"step %d: %s should be broken" % [index, EXPECTED_BROKEN[index]]
		)
