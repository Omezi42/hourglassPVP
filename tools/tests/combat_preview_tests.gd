extends RefCounted
## 攻撃の予測(`MatchCombatPreview`)と打点アシストが、実際の結果と同じ数を出すかの検証。
## Architecture.md 3章「戦闘の処理順序」・4.0.2節に対応する。

const A := MatchState.Side.A
const B := MatchState.Side.B
const SLOT := 2
const FACE := -1
## 戦わせる相手。体力は毒砂でしか砕けないものと、ふつうに砕けるもの。
const FOE_ID := "lock"
const FOE_SHAPES := [[7, 0], [7, 1], [6, 2], [2, 1]]
## 総量の条件をまたぐよう、札の総量から減らした駒も戦わせる。
const LOST_GRAINS := 2

var _assert: Callable


## 打点アシストが問い合わせる画面の代わり。
class StubScreen:
	extends Control
	var state: MatchState
	var my_side := A

	func is_interactive() -> bool:
		return true


func run(assert_true: Callable) -> void:
	_assert = assert_true
	_test_preview_matches_the_fight()
	_test_total_word_is_decided_before_the_clash()
	_test_damage_assist_counts_the_real_damage()


## 効果を持たない全部の札で、攻める側・守る側の両方を、粒の分け方ごとに比べる。
func _test_preview_matches_the_fight() -> void:
	for card in CardLibrary.all_cards():
		if card.is_spell or not card.effects.is_empty() or card.cannot_attack:
			continue
		var wrong: Array[String] = []
		for total in range(maxi(card.total_sand - LOST_GRAINS, 2), card.total_sand + 1):
			for health in range(1, total):
				for shape: Array in FOE_SHAPES:
					wrong.append_array(_mismatch(card, [health, total - health], shape, false))
					wrong.append_array(_mismatch(card, [health, total - health], shape, true))
		_assert.call(wrong.is_empty(), "予測と結果が同じ: %s %s" % [card.id, wrong.slice(0, 2)])


func _mismatch(card: CardData, mine: Array, foe: Array, defending: bool) -> Array[String]:
	var state := _new_match()
	var other := CardLibrary.find_by_id(FOE_ID)
	_place(state, A, other if defending else card, foe if defending else mine)
	_place(state, B, card if defending else other, mine if defending else foe)
	var found: Array[String] = []
	var targets := [SLOT] if defending else [SLOT, FACE]
	for target: int in targets:
		if not state.can_attack(A, SLOT, target):
			continue
		var fought := _copy_of(state)
		var said := MatchCombatPreview.compute(state, A, SLOT, target)
		fought.attack(A, SLOT, target)
		var target_left := int(fought.hp[B]) if target == FACE else _health(fought, B)
		if said["target_health"] != target_left or said["attacker_health"] != _health(fought, A):
			var fields := [mine, foe, "守る側" if defending else "攻める側", target]
			found.append("%s 相手%s %s 狙い%d" % fields)
		fought.free()
	state.free()
	return found


## ミドル(5粒のとき毒砂)は、反撃で粒が減っても、ぶつかる前に5粒なら砕く。
func _test_total_word_is_decided_before_the_clash() -> void:
	var middle := CardLibrary.find_by_id("middle")
	for shape: Array in [[[3, 2], true], [[4, 2], false]]:
		var state := _new_match()
		_place(state, A, middle, shape[0])
		_place(state, B, CardLibrary.find_by_id(FOE_ID), [7, 1])
		state.attack(A, SLOT, SLOT)
		var broken: bool = state.board[B][SLOT] == null
		_assert.call(broken == shape[1], "毒砂はぶつかる前の総量で決まる: %s" % [shape[0]])
		state.free()


## フェイズ(5粒のときダメージ2倍)も、相手を倒しきれるなら「決着可能」と出る。
func _test_damage_assist_counts_the_real_damage() -> void:
	var screen := StubScreen.new()
	screen.state = _new_match()
	_place(screen.state, A, CardLibrary.find_by_id("phase"), [3, 2])
	screen.state.hp[B] = 4
	var assist := CardMatchDamageAssist.new(screen)
	assist.sync()
	_assert.call(assist._total_attack == 4, "直接打点は2倍になった後のダメージ")
	_assert.call(assist._is_lethal, "2倍で倒しきれるなら決着可能")
	screen.state.attack(A, SLOT, FACE)
	_assert.call(int(screen.state.hp[B]) == 0, "表示どおりに倒しきれる")
	assist.free()
	screen.state.free()
	screen.free()


func _new_match() -> MatchState:
	var state := MatchState.new()
	state.start_match(CardPresetDecks.basic(), CardPresetDecks.basic(), A, 1)
	return state


func _place(state: MatchState, side: int, card: CardData, shape: Array) -> void:
	var unit := CardInstance.new(card)
	unit.health = shape[0]
	unit.attack = shape[1]
	unit.summoned_this_turn = false
	state.board[side][SLOT] = unit


func _copy_of(state: MatchState) -> MatchState:
	return SpellForecast.fork(state)


func _health(state: MatchState, side: int) -> int:
	var unit: CardInstance = state.board[side][SLOT]
	return 0 if unit == null else unit.health
