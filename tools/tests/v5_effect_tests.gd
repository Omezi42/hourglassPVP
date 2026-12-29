extends RefCounted
## 設置効果・反転トリガーの解決と、紋章を飛ばす信号(`effect_struck` / `effect_struck_many`)の検証。

var _assert: Callable


func run(assert_true: Callable) -> void:
	_assert = assert_true
	_test_on_play_effects()
	_test_effect_struck_styles()
	_test_effect_struck_many_hits_all_enemies()
	_test_flip_trigger_adds_total()


func _card(id: String) -> CardData:
	return CardLibrary.find_by_id(id)


## 同じカードを30枚並べた検証用デッキ。
func _deck_of(id: String) -> Array:
	var cards: Array = []
	for i in MatchState.DECK_SIZE:
		cards.append(_card(id))
	return cards


func _new_match(deck_a_id: String = "sand", deck_b_id: String = "sand") -> MatchState:
	var state := MatchState.new()
	state.start_match(_deck_of(deck_a_id), _deck_of(deck_b_id), MatchState.Side.A, 12345)
	return state


## 検証したい場面を直接作るため、手札の先頭へカードを差し込んでから出す。
func _force_play(state: MatchState, side: int, id: String, slot: int) -> CardInstance:
	var previous_turn: int = state.current_turn
	state.current_turn = side
	state.hand[side].push_front(_card(id))
	state.mana[side] = MatchState.MAX_MANA
	state.play_card(side, 0, slot)
	state.current_turn = previous_turn
	return state.board[side][slot]


## 単体を狙う設置効果は `MatchState.effect_struck` を、効果の種類に応じた型で
## 発行する(GameDesign.md 9章)。紋章の演出(`CardMatchEffectStrike`)が正しい型で
## 組まれるための前提であり、ここでは信号そのものを検証する。
func _test_effect_struck_styles() -> void:
	var state := _new_match()
	var styles: Array[int] = []
	state.effect_struck.connect(
		func(_ss: int, _sl: int, _ts: int, _tl: int, style: int, _origin: int) -> void:
			styles.append(style)
	)

	# 相手プレイヤーへ直接ダメージを与える効果は「打撃」型で飛ぶ。
	_force_play(state, MatchState.Side.A, "sword", 0)
	_assert.call(
		styles.size() == 1 and styles[0] == CardEnums.EffectVisualStyle.STRIKE,
		"sword's hit on the player should use the strike style"
	)
	styles.clear()

	# 相手の砂時計へダメージを与える効果も「打撃」型で飛ぶ。
	_force_play(state, MatchState.Side.B, "sand", 0)
	_force_play(state, MatchState.Side.A, "hammer", 1)
	_assert.call(
		styles.size() == 1 and styles[0] == CardEnums.EffectVisualStyle.STRIKE,
		"hammer's hit on an enemy unit should use the strike style"
	)
	styles.clear()

	# 味方1体を強化する効果は「恵与」型で飛ぶ(既に場にいる sword/hammer が対象になる)。
	_force_play(state, MatchState.Side.A, "wand", 2)
	_assert.call(
		styles.size() == 1 and styles[0] == CardEnums.EffectVisualStyle.DESCEND,
		"wand's buff on an ally should use the descend style"
	)
	styles.clear()

	# 相手のキーワード・効果を消す効果は「払拭」型で飛ぶ。
	_force_play(state, MatchState.Side.A, "blank", 3)
	_assert.call(
		styles.size() == 1 and styles[0] == CardEnums.EffectVisualStyle.DRAIN,
		"blank's silence on an enemy should use the drain style"
	)
	styles.clear()

	# 体力と攻撃力を入れ替える効果は「反転」型で飛ぶ。
	_force_play(state, MatchState.Side.A, "eye", 4)
	_assert.call(
		styles.size() == 1 and styles[0] == CardEnums.EffectVisualStyle.SPIN,
		"eye's stat swap on an enemy should use the spin style"
	)


## 相手全体を狙う打撃効果(スイープ等)は、単体版(`effect_struck`)ではなく
## `effect_struck_many` を1度だけ、対象の数ぶんの entries を添えて発行する
## (GameDesign.md 9章)。
func _test_effect_struck_many_hits_all_enemies() -> void:
	var state := _new_match()
	var single_styles: Array[int] = []
	var many_calls: Array[Dictionary] = []
	state.effect_struck.connect(
		func(_ss: int, _sl: int, _ts: int, _tl: int, style: int, _origin: int) -> void:
			single_styles.append(style)
	)
	state.effect_struck_many.connect(
		func(_ss: int, _sl: int, targets: Array, style: int, _origin: int) -> void:
			many_calls.append({"targets": targets, "style": style})
	)

	_force_play(state, MatchState.Side.B, "sand", 0)
	_force_play(state, MatchState.Side.B, "sand", 1)
	_force_play(state, MatchState.Side.A, "sweep", 0)

	_assert.call(
		many_calls.size() == 1, "sweep should emit effect_struck_many exactly once per cast"
	)
	_assert.call(
		single_styles.is_empty(), "sweep should not also emit the single-target effect_struck"
	)
	if many_calls.size() == 1:
		var call: Dictionary = many_calls[0]
		_assert.call(
			call["style"] == CardEnums.EffectVisualStyle.STRIKE,
			"sweep hitting the whole enemy board should use the strike style"
		)
		var targets: Array = call["targets"]
		_assert.call(
			targets.size() == 2, "sweep should list both enemy units it struck as one cohort"
		)


func _test_on_play_effects() -> void:
	var state := _new_match()
	_force_play(state, MatchState.Side.A, "sword", 0)
	_assert.call(state.hp[MatchState.Side.B] == MatchState.INITIAL_HP - 2, "sword deals 2 on play")

	var hand_before: int = state.hand[MatchState.Side.A].size()
	_force_play(state, MatchState.Side.A, "echo", 1)
	_assert.call(
		state.hand[MatchState.Side.A].size() == hand_before + 1, "echo should draw one card"
	)

	var victim := _force_play(state, MatchState.Side.B, "sand", 0)
	victim.drop_sand(1)
	_force_play(state, MatchState.Side.A, "eye", 2)
	_assert.call(victim.health == 1 and victim.attack == 4, "eye should swap the enemy's stats")

	var swarm_before: int = state.hp[MatchState.Side.B]
	_force_play(state, MatchState.Side.A, "swarm", 3)
	_assert.call(
		state.hp[MatchState.Side.B] == swarm_before - state.units(MatchState.Side.B).size(),
		"swarm should deal 1 per enemy unit"
	)

	_force_play(state, MatchState.Side.A, "hammer", 4)
	_assert.call(state.units(MatchState.Side.B).size() == 0, "hammer should destroy an enemy unit")

	_force_play(state, MatchState.Side.B, "wall", 0)
	_force_play(state, MatchState.Side.B, "wall", 1)
	_force_play(state, MatchState.Side.A, "sweep", 5)
	var wall_total: int = _card("wall").total_sand
	var shaved: int = _card("sweep").effects_for(CardEnums.Trigger.ON_PLAY)[0].value
	for unit in state.units(MatchState.Side.B):
		_assert.call(
			unit.health == wall_total - shaved, "sweep should shave sand off every enemy unit"
		)


func _test_flip_trigger_adds_total() -> void:
	var state := _new_match()
	var unit := _force_play(state, MatchState.Side.A, "glow", 0)
	unit.summoned_this_turn = false
	unit.drop_sand(2)
	state.flip(MatchState.Side.A, 0)
	# 砂を2粒落としてから反転するので、体力=2 / 攻撃力=総量-2。そこへ総量+1。
	var total: int = _card("glow").total_sand
	_assert.call(
		unit.health == 3 and unit.attack == total - 2, "the flip trigger should add one grain"
	)
