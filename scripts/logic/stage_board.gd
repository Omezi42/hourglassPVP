class_name StageBoard
extends RefCounted
## 決まった始まりの局面(`PuzzleStageData`)を `MatchState` へ写す。
## リーサルパズル(GameDesign.md 24章)と誘導対局(18章)が使う。


## `mine` の側から見た局面を写す。**駒は出したターン扱いを解いて置く**
## (そのままだと反転も攻撃もできず、どの局面も解けない)。
static func apply(state: MatchState, mine: int, stage: PuzzleStageData) -> void:
	var foe := MatchState.other_side(mine)
	state.hp[mine] = stage.own_hp
	state.hp[foe] = stage.foe_hp
	state.max_mana[mine] = stage.mana
	state.mana[mine] = stage.mana
	state.coin_available[mine] = false
	state.hand[mine] = _hand(stage.hand_ids)
	state.hand[foe] = []
	state.board[mine] = _units(stage.own_units)
	state.board[foe] = _units(stage.foe_units)
	# **`hp_changed` は出さない。**画面は `refresh()` が `state.hp` を直接読んで情報帯を更新するため不要な上、
	# `CardMatchSound`/`CardMatchLog` がこの信号を「初期HP24 → 局面のHP」の被弾/回復として解釈し、
	# 開始直後に誤った演出とログを出す。
	state.mana_changed.emit(mine, state.mana[mine], state.max_mana[mine])
	state.hand_changed.emit(mine)
	state.board_changed.emit(mine)
	state.board_changed.emit(foe)


static func _hand(ids: Array[String]) -> Array:
	var cards: Array = []
	for id in ids:
		var card := CardLibrary.find_by_id(id)
		if card != null:
			cards.append(card)
	return cards


static func _units(rows: Array[String]) -> Array:
	var slots: Array = []
	slots.resize(MatchState.BOARD_SIZE)
	for i in mini(rows.size(), MatchState.BOARD_SIZE):
		var parsed := PuzzleStageData.parse_unit(rows[i])
		if parsed.is_empty():
			continue
		var unit := CardInstance.new(parsed["card"])
		unit.health = int(parsed["health"])
		unit.attack = int(parsed["attack"])
		unit.summoned_this_turn = false
		slots[i] = unit
	return slots
