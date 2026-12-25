class_name TurnEndPicks
extends RefCounted
## 自分のターンの終わりに1体を選ぶ効果(GameDesign.md 6章「だれが1体を選ぶか」)の、選ぶ駒と選べる相手。
## 選んだ結果は「枠ごとに対象の枠を並べた配列」で手(`MatchAction.end_turn()`)に載る。

## 選んでいない枠。
const NONE := -1


## まだ何も選んでいない配列。
static func blank() -> Array:
	var picks: Array = []
	picks.resize(MatchState.BOARD_SIZE)
	picks.fill(NONE)
	return picks


## その駒がターンの終わりに1体を選ぶ効果。無ければ null。
static func choosing_effect(unit: CardInstance) -> CardEffectData:
	if unit == null:
		return null
	for effect in unit.effects_for(CardEnums.Trigger.ON_TURN_END):
		if effect.picks_target():
			return effect
	return null


## 選ぶ相手がいる側。
static func target_side(side: int, effect: CardEffectData) -> int:
	if effect.target == CardEnums.EffectTarget.ALLY_UNIT:
		return side
	return MatchState.other_side(side)


## `slot` の駒が選べる相手の枠。
static func candidates(state: MatchState, side: int, slot: int) -> Array[int]:
	var found: Array[int] = []
	var effect := choosing_effect(state.board[side][slot])
	if effect == null:
		return found
	var there := target_side(side, effect)
	for at in MatchState.BOARD_SIZE:
		var unit: CardInstance = state.board[there][at]
		if unit == null or unit.is_dead() or (there == side and at == slot):
			continue
		if CardEffectResolver.eligible_target(unit, effect):
			found.append(at)
	return found


## 選ぶ相手が2体以上いて、使う人に聞く駒の枠(左から)。
static func pending(state: MatchState, side: int) -> Array[int]:
	var found: Array[int] = []
	for slot in MatchState.BOARD_SIZE:
		if candidates(state, side, slot).size() >= 2:
			found.append(slot)
	return found


## `slot` の駒の効果へ渡す対象の指定。選んでいなければ空(解決の既定に任せる)。
static func hint(state: MatchState, side: int, slot: int, picks: Array) -> Dictionary:
	if slot >= picks.size():
		return {}
	var picked := int(picks[slot])
	var effect := choosing_effect(state.board[side][slot])
	if effect == null or picked < 0 or picked >= MatchState.BOARD_SIZE:
		return {}
	return {"side": target_side(side, effect), "slot": picked}
