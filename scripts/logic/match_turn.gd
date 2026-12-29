class_name MatchTurn
extends RefCounted
## 手番の始まりと終わり(GameDesign.md 3章・5章)。
## 状態を持たず、対局は引数で受け取る(参照を持つと、対局の写しを作るたびに持ち合いの後始末が要るため)。


## 手番を始める。
static func begin(state: MatchState) -> void:
	state.turn_count += 1
	var side := state.current_turn
	state.flips_this_turn.clear()
	state.max_mana[side] = mini(state.max_mana[side] + 1, MatchState.MAX_MANA)
	# 持ち越しは回復に足してから、「次 −n」を引く(GameDesign.md 6章)。
	var refilled := mini(
		state.max_mana[side] + int(state.mana_carry.get(side, 0)), MatchState.MAX_MANA
	)
	state.mana[side] = maxi(refilled - int(state.mana_debt.get(side, 0)), 0)
	state.mana_debt[side] = 0
	state.mana_carry[side] = 0
	state.mana_changed.emit(side, state.mana[side], state.max_mana[side])
	for unit in state.units(side):
		unit.begin_turn()
	state.draw(side, 1, false)
	state.board_changed.emit(side)
	state.turn_started.emit(side)


## 手番を終えて相手へ移す(`MatchState.end_turn()` の本体)。
static func end(state: MatchState, picks: Array = []) -> void:
	if state._match_over:
		return
	var side := state.current_turn
	# 自分でターンを終えたなら席にいる。連続の時間切れは数え直す(GameDesign.md 5章)。
	# **`time_up()` はこの後でカウントを書き戻す**ため、ここで消えても矛盾しない。
	state.turn_forfeits[side] = 0
	_resolve_end_effects(state, side, picks)
	CardSealEffects.release_turn_locks(state, side)
	if state._match_over:
		return
	_store_mana_carry(state, side)
	state._refresh_held_keywords()
	for slot in MatchState.BOARD_SIZE:
		var unit: CardInstance = state.board[side][slot]
		if unit == null:
			continue
		# 静止の駒は落ちない。落ちていないのに砂が流れる演出を出さない。
		if unit.tick(state.sand_drop_count) > 0:
			state.unit_ticked.emit(side, slot)
		if unit.is_dead():
			state._destroy_unit(side, slot)
	CardTurncoatEffects.return_loaned(state, side)
	state.board_changed.emit(side)
	if state._deck_exhausted[side]:
		state.fatigue_damage.emit(side, MatchState.FATIGUE_DAMAGE)
		state.damage_player(side, MatchState.FATIGUE_DAMAGE)
		state.finished_by_fatigue = state._match_over
	if state._match_over:
		return
	if state.turn_count >= MatchState.MAX_TURNS:
		state._finish(-1, MatchState.EndReason.DRAW)
		return
	state.current_turn = MatchState.other_side(side)
	begin(state)


## 落砂(GameDesign.md 6章):砂を1粒落とす**直前**に発動する。
## 落とす前なのは、その1粒で壊れる駒にも最後の1回を働かせるため
## (壊れたあとは余砂が受け持つ)。
static func _resolve_end_effects(state: MatchState, side: int, picks: Array) -> void:
	for slot in MatchState.BOARD_SIZE:
		var unit: CardInstance = state.board[side][slot]
		if unit == null:
			continue
		state._fire(
			side, unit, CardEnums.Trigger.ON_TURN_END, TurnEndPicks.hint(state, side, slot, picks)
		)
	state._cleanup_dead()


## 手番の終わりに残したマナを、持ち越す駒がいれば次の手番へ預ける。持ち越すのは1回ぶん(2体いても足さない)。
static func _store_mana_carry(state: MatchState, side: int) -> void:
	if CardEarlyBellEffects.carries_mana(state, side):
		state.mana_carry[side] = maxi(int(state.mana[side]), 0)


## 持ち時間が尽きた手番を渡す(`MatchState.time_up()` の本体)。
static func time_up(state: MatchState, side: int) -> bool:
	if state._match_over or state.current_turn != side:
		return false
	var count: int = int(state.turn_forfeits.get(side, 0)) + 1
	state.turn_forfeited.emit(side, count)
	if count >= MatchState.TURN_FORFEIT_LIMIT:
		state._finish(MatchState.other_side(side), MatchState.EndReason.TIMEOUT)
		return true
	end(state)
	# `end()` が0へ戻した後に書き戻す。順序を逆にすると連続を数えられない。
	state.turn_forfeits[side] = count
	return true
