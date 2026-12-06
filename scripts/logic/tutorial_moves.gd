class_name TutorialMoves
extends RefCounted
## 誘導対局の台本の1手(`TutorialScriptData.steps` の要素)を、盤面の実際の駒・手札へ結びつける
## (GameDesign.md 18章)。台本の参照名 → 駒の表(`refs`)を元に、次の3つを答える。
##   - CPUが指す手(`cpu_action()`)
##   - プレイヤーの操作を通してよいか(`allows_*()`。関門の判定の中身)
##   - 起きた出来事が台本の手の達成か(`played_unit()` / `matches_*()`)
## 進行(どの手にいるか・説明を出すか)は持たない。それは `CardMatchTutorial` が決める。

var _state: MatchState
var _my_side: int
## 台本の参照名 → CardInstance。`CardMatchTutorial` と同じ辞書を共有する。
var _refs: Dictionary


func _init(state: MatchState, my_side: int, refs: Dictionary) -> void:
	_state = state
	_my_side = my_side
	_refs = refs


static func is_step(step: Dictionary, side_tag: String, kind: String) -> bool:
	return not step.is_empty() and step.get("side", "") == side_tag and step.get("kind", "") == kind


func side_for(tag: String) -> int:
	if tag == "a":
		return _my_side
	if tag == "b":
		return MatchState.other_side(_my_side)
	return -1


func slot_of(side: int, ref: String) -> int:
	if ref.is_empty():
		return -1
	var target: CardInstance = _refs.get(ref)
	if target == null:
		return -1
	for slot in MatchState.BOARD_SIZE:
		if _state.board[side][slot] == target:
			return slot
	return -1


func hand_index_of(side: int, card_id: String) -> int:
	var hand: Array = _state.hand[side]
	for i in hand.size():
		var card: CardData = hand[i]
		if card.id == card_id:
			return i
	return -1


## 台本の手を `MatchAction` の形で返す。指せないときは空。
func cpu_action(side: int, step: Dictionary) -> Dictionary:
	match str(step.get("kind", "")):
		"play":
			return _play_action(side, step)
		"attack":
			return _attack_action(side, step)
		"flip":
			var slot := slot_of(side, str(step.get("actor_ref", "")))
			return {} if slot < 0 else MatchAction.flip(side, slot)
		"flip_right":
			return _flip_right_action(side, step)
		"end_turn":
			return MatchAction.end_turn(side)
	return {}


# --- 関門の判定(GameDesign.md 18章) -------------------------------------


func allows_hand_select(step: Dictionary, index: int) -> bool:
	if not is_step(step, "a", "play"):
		return false
	var hand: Array = _state.hand[_my_side]
	return index >= 0 and index < hand.size() and hand[index].id == str(step.get("card_id", ""))


## 手札を選ばずに自分の駒を選ぶ操作(攻撃/反転の手を始める)。
func allows_board_select(step: Dictionary, slot: int) -> bool:
	if not is_step(step, "a", "attack") and not is_step(step, "a", "flip"):
		return false
	return slot_of(_my_side, str(step.get("actor_ref", ""))) == slot


## target_slot が -1 なら本体。
func allows_attack_target(step: Dictionary, target_slot: int) -> bool:
	if not is_step(step, "a", "attack"):
		return false
	if str(step.get("target_kind", "")) == "face":
		return target_slot < 0
	if target_slot < 0:
		return false
	return slot_of(MatchState.other_side(_my_side), str(step.get("target_ref", ""))) == target_slot


func allows_flip_right_target(step: Dictionary, target_side: int, slot: int) -> bool:
	if not is_step(step, "a", "flip_right"):
		return false
	var wants_side := _flip_right_target_side(_my_side, step)
	return (
		target_side == wants_side and slot_of(wants_side, str(step.get("target_ref", ""))) == slot
	)


# --- 出来事が台本の手の達成か -------------------------------------------


## 出したのが台本のカードなら、置かれた駒を返す。違えば null。
func played_unit(step: Dictionary, side: int, slot: int) -> CardInstance:
	if not _is_move_by(step, "play", side):
		return null
	var unit: CardInstance = _state.board[side][slot]
	if unit == null or unit.data.id != str(step.get("card_id", "")):
		return null
	return unit


func matches_attack(step: Dictionary, side: int, slot: int, target_slot: int) -> bool:
	if not _is_move_by(step, "attack", side):
		return false
	var actor: CardInstance = _state.board[side][slot]
	if actor == null or actor != _refs.get(str(step.get("actor_ref", ""))):
		return false
	var wants_face := str(step.get("target_kind", "")) == "face"
	if wants_face != (target_slot < 0):
		return false
	return (
		wants_face
		or slot_of(MatchState.other_side(side), str(step.get("target_ref", ""))) == target_slot
	)


func matches_flip(step: Dictionary, side: int, slot: int) -> bool:
	if not _is_move_by(step, "flip", side):
		return false
	var unit: CardInstance = _state.board[side][slot]
	return unit != null and unit == _refs.get(str(step.get("actor_ref", "")))


func matches_flip_right(step: Dictionary, actor_side: int, target_side: int, slot: int) -> bool:
	if not _is_move_by(step, "flip_right", actor_side):
		return false
	if _flip_right_target_side(actor_side, step) != target_side:
		return false
	var unit: CardInstance = _state.board[target_side][slot]
	return unit != null and unit == _refs.get(str(step.get("target_ref", "")))


## 台本の手が `kind` で、`side` の陣営の手か。
func _is_move_by(step: Dictionary, kind: String, side: int) -> bool:
	return str(step.get("kind", "")) == kind and side_for(str(step.get("side", ""))) == side


# --- CPUの手の組み立て ---------------------------------------------------


func _play_action(side: int, step: Dictionary) -> Dictionary:
	var hand_index := hand_index_of(side, str(step.get("card_id", "")))
	var empty: Array = _state.empty_slots(side)
	if hand_index < 0 or empty.is_empty():
		return {}
	return MatchAction.play(side, hand_index, empty[0])


func _attack_action(side: int, step: Dictionary) -> Dictionary:
	var actor_slot := slot_of(side, str(step.get("actor_ref", "")))
	if actor_slot < 0:
		return {}
	if str(step.get("target_kind", "")) == "face":
		return MatchAction.attack(side, actor_slot, -1)
	var target_slot := slot_of(MatchState.other_side(side), str(step.get("target_ref", "")))
	return {} if target_slot < 0 else MatchAction.attack(side, actor_slot, target_slot)


func _flip_right_action(side: int, step: Dictionary) -> Dictionary:
	var target_side := _flip_right_target_side(side, step)
	var target := slot_of(target_side, str(step.get("target_ref", "")))
	return {} if target < 0 else MatchAction.flip_right(side, target_side, target)


func _flip_right_target_side(actor_side: int, step: Dictionary) -> int:
	return (
		actor_side
		if str(step.get("target_side", "")) == "own"
		else MatchState.other_side(actor_side)
	)
