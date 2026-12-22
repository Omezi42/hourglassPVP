class_name TutorialFocus
extends RefCounted
## 誘導対局で光らせる場所の矩形(GameDesign.md 18章)。いま触るもの(輪郭)と、
## いま話題にしている数字(色違いの光)を、台本の1手から対局画面の座標へ写す。
## いつ光らせるか(説明を読んでいる間か)は `CardMatchTutorial` が決め、ここは場所だけを答える。

const CENTER_SLOT := 2

var _screen: Control
var _state: MatchState
var _my_side: int
## 台本の参照名 → 盤面の枠(`TutorialMoves.slot_of()`)。
var _slot_of: Callable


func _init(screen: Control, state: MatchState, my_side: int, slot_of: Callable) -> void:
	_screen = screen
	_state = state
	_my_side = my_side
	_slot_of = slot_of


## 台本の手が求める操作の場所。
func action_rects(step: Dictionary) -> Array[Rect2]:
	var found: Array[Rect2] = []
	match str(step.get("kind", "")):
		"play":
			found.append_array(_play_rects(str(step.get("card_id", ""))))
		"end_turn":
			found.append(_screen._geometry.end_turn_button_rect())
		"attack":
			found.append_array(_attack_rects(step))
		"flip":
			var slot: int = _slot_of.call(_my_side, str(step.get("actor_ref", "")))
			if _chosen(slot):
				found.append(Rect2(_screen._flip_button.position, _screen.layout.flip_button_size))
			elif slot >= 0:
				found.append(_slot_rect(_my_side, slot))
		"flip_right":
			# 反転権のボタンを押す前はボタンを、押した後は対象を囲む(攻撃の段と同じ2段階)。
			if not _screen.selection.is_flip_right():
				found.append(_screen._flip_right.button_rect())
				return found
			var wants_side := (
				_my_side
				if str(step.get("target_side", "")) == "own"
				else MatchState.other_side(_my_side)
			)
			var target: int = _slot_of.call(wants_side, str(step.get("target_ref", "")))
			if target >= 0:
				found.append(_slot_rect(wants_side, target))
	return found


## 説明で話題にしている数字(GameDesign.md 18章)。守護の説明では、数字ではなくその駒を囲む。
func topic_rects(step: Dictionary) -> Array[Rect2]:
	var found: Array[Rect2] = []
	var topic := str(step.get("topic", ""))
	if topic == "foe_hp":
		found.append(_screen._geometry.hp_target_global_rect(MatchState.other_side(_my_side)))
		return found
	for side: int in [_my_side, MatchState.other_side(_my_side)]:
		var slot: int = _slot_of.call(side, str(step.get("topic_ref", "")))
		if slot < 0:
			continue
		if topic == "stats":
			found.append_array(_screen._geometry.unit_stat_rects(side, slot))
		else:
			found.append(_slot_rect(side, slot))
	return found


## 手札を選ぶ前は台本の札を、選んだ後は中央の台座を囲む(出す先は空いていればどこでもよい)。
func _play_rects(card_id: String) -> Array[Rect2]:
	var found: Array[Rect2] = []
	if _screen.selection.is_hand_selection():
		found.append(_slot_rect(_my_side, CENTER_SLOT))
		return found
	var hand: Array = _state.hand[_my_side]
	for i in hand.size():
		var card: CardData = hand[i]
		if card.id == card_id and i < _screen._hand_views.size():
			found.append(_screen._geometry.view_rect(_screen._hand_views[i]))
			break
	return found


## 攻撃の段は2段階で囲む。自分の駒を選ぶ前は台本の駒を、選んだ後はその駒で殴る相手
## (駒か本体のHP帯)を囲み、次に押す場所へ視線を運ぶ(GameDesign.md 18章)。
func _attack_rects(step: Dictionary) -> Array[Rect2]:
	var found: Array[Rect2] = []
	var actor_slot: int = _slot_of.call(_my_side, str(step.get("actor_ref", "")))
	if actor_slot < 0:
		return found
	var foe_side := MatchState.other_side(_my_side)
	if _chosen(actor_slot):
		if str(step.get("target_kind", "")) == "face":
			found.append(_screen._geometry.hp_target_global_rect(foe_side))
		else:
			var target_slot: int = _slot_of.call(foe_side, str(step.get("target_ref", "")))
			if target_slot >= 0:
				found.append(_slot_rect(foe_side, target_slot))
		return found
	found.append(_slot_rect(_my_side, actor_slot))
	return found


func _chosen(slot: int) -> bool:
	var chosen: CardMatchSelection = _screen.selection
	return chosen.is_board_selection() and chosen.slot == slot


func _slot_rect(side: int, slot: int) -> Rect2:
	return _screen._geometry.view_rect(_screen.view_at(side, slot))
