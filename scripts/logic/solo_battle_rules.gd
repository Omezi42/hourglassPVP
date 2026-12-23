class_name SoloBattleRules
extends RefCounted
## ソロモードの対局1つぶんに重ねる規則(GameDesign.md 27章、Architecture.md 10.15節)。
##
## 関門・主の特殊ルールと初期盤面・HP・特殊勝利条件の監視を、画面を持たない `MatchState` へ当てる。
## 対局画面(`CardMatchSolo`)と自動対局の測定(`tools/balance/run_solo_gates.gd`)が同じ規則で
## 対局を作るため、ここへ1か所にまとめる。

## 特殊勝利条件の残りの数が変わりうる瞬間(対局中の札の更新用)。
signal progressed

## 急ぎの主の砂時計が、場に出た瞬間に落とす砂(GameDesign.md 27章「主」)。
const HASTY_DROP := 2

## 特殊勝利条件で決着を付けたか(その投了はプレイヤーの投了ではない。GameDesign.md 22章)。
var decided := false
var _state: MatchState
var _mine := MatchState.Side.A
var _gate: SoloGateData = null


static func own_deck(challenge: SoloChallenge) -> Array:
	return challenge.deck


## 相手の山札。自分のデッキの写しを使う相手と、疾走と落ちた砂を足す相手がある。
static func foe_deck(challenge: SoloChallenge) -> Array:
	var gate := challenge.gate
	var cards: Array = (
		challenge.deck if gate.foe_uses_player_deck else CardCpuDecks.deck_of(challenge.cpu_deck)
	)
	return quick_deck(cards) if gate.foe_quick else cards


## 砂時計に疾走と、出た瞬間に落ちる砂のぶんの攻撃力を足した写し。元から疾走を持つものは変えない。
## **共有の `CardData` は書き換えない**(他のモードへ漏らさないため)。
static func quick_deck(cards: Array) -> Array:
	var result: Array = []
	for card: CardData in cards:
		if card.is_spell or card.keywords.has(CardEnums.Keyword.QUICK):
			result.append(card)
			continue
		var copy: CardData = card.duplicate()
		var keywords := copy.keywords.duplicate()
		keywords.append(CardEnums.Keyword.QUICK)
		copy.keywords = keywords
		copy.initial_attack += HASTY_DROP
		result.append(copy)
	return result


## `start_match()`(マリガン待ち)の直後、マリガンより前に呼ぶ。
## **`hp_changed` は出さない。**画面はHPを直接読み、音とログがこの信号を被弾と誤読するため。
func apply(state: MatchState, mine: int, challenge: SoloChallenge) -> void:
	_state = state
	_mine = mine
	_gate = challenge.gate
	var gate := _gate
	var foe := MatchState.other_side(mine)
	var foe_delta := challenge.foe_hp_delta()
	if foe_delta != 0:
		state.hp[foe] = maxi(state.hp[foe] + foe_delta, 1)
		state.hp_max[foe] = maxi(MatchState.INITIAL_HP, state.hp[foe])
	state.sand_drop_count = gate.sand_drop_count
	state.flip_disabled = gate.flip_disabled
	state.clash_damage_multiplier = gate.clash_damage_multiplier
	if gate.flip_rights != 0:
		state.flip_right_remaining[mine] = gate.flip_rights
		state.flip_right_remaining[foe] = gate.flip_rights
	_place(state, mine, gate.own_board_units)
	_place(state, foe, gate.foe_board_units)
	state.board_changed.emit(mine)
	state.board_changed.emit(foe)
	match gate.win_condition:
		SoloGateData.WinCondition.SURVIVE_TURNS:
			state.turn_started.connect(_on_turn_started_for_survival)
		SoloGateData.WinCondition.WIN_WITHIN_TURNS:
			state.turn_started.connect(_on_turn_started_for_deadline)
		SoloGateData.WinCondition.DESTROY_ALL_ENEMY_UNITS:
			state.unit_destroyed.connect(_on_unit_destroyed_for_wipe)


## 自分の手番の数。`turn_count` は両者の通し数で、先手は常にプレイヤー。
static func own_turns(state: MatchState) -> int:
	return ceili(state.turn_count / 2.0)


## 特殊勝利条件の残りの数(対局中の札・結果)。持たない関門は-1。
static func remaining_for(state: MatchState, mine: int, gate: SoloGateData) -> int:
	if gate == null or state == null:
		return -1
	match gate.win_condition:
		SoloGateData.WinCondition.SURVIVE_TURNS, SoloGateData.WinCondition.WIN_WITHIN_TURNS:
			return own_turns_left(state, gate)
		SoloGateData.WinCondition.DESTROY_ALL_ENEMY_UNITS:
			return state.units(MatchState.other_side(mine)).size()
		_:
			return -1


## 目標の手番までの自分の手番の数。`turn_count`は両者の手番を通しで数えるため半分(切り上げ)。
static func own_turns_left(state: MatchState, gate: SoloGateData) -> int:
	var turns_left := gate.survive_turns + 1 - state.turn_count
	return maxi(ceili(turns_left / 2.0), 1)


## 盤面の初期配置。`PuzzleStageData`と同じ`"id:体力:攻撃力"`の表現を読む。
func _place(state: MatchState, side: int, rows: Array[String]) -> void:
	var slots: Array = state.board[side]
	for i in mini(rows.size(), MatchState.BOARD_SIZE):
		var parsed := PuzzleStageData.parse_unit(rows[i])
		if parsed.is_empty():
			continue
		var unit := CardInstance.new(parsed["card"])
		unit.health = int(parsed["health"])
		unit.attack = int(parsed["attack"])
		unit.summoned_this_turn = false
		slots[i] = unit


## 指定ターン数を生き延びた。通常のHP0での敗北判定はそのまま生かしておく。
func _on_turn_started_for_survival(side: int) -> void:
	if _state.is_match_over() or side != _mine:
		return
	if _state.turn_count > _gate.survive_turns:
		decided = true
		_state.surrender(MatchState.other_side(_mine))
	progressed.emit()


## 期限の手番までに倒せなかった(速攻勝負)。期限を超えた相手の手番の始まりで自分を投了させる。
func _on_turn_started_for_deadline(side: int) -> void:
	if _state.is_match_over():
		return
	if side != _mine and _state.turn_count > _gate.survive_turns:
		decided = true
		_state.surrender(_mine)
	progressed.emit()


## 相手の場の砂時計をすべて破壊した(空にする)。
func _on_unit_destroyed_for_wipe(side: int, _slot: int, _card: CardData) -> void:
	if _state.is_match_over() or side == _mine:
		return
	if _state.units(side).is_empty():
		decided = true
		_state.surrender(side)
	progressed.emit()
