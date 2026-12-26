class_name MatchCombat
extends RefCounted
## 攻撃と戦闘の解決(GameDesign.md 4章)。だれを攻撃できるかの問い合わせ(`can_attack()` など)は `MatchState` が持つ。
## 状態を持たず、対局は引数で受け取る(参照を持つと、対局の写しを作るたびに持ち合いの後始末が要るため)。


## 攻撃する(`MatchState.attack()` の本体)。
static func attack(state: MatchState, side: int, slot: int, target_slot: int) -> bool:
	if not state.can_attack(side, slot, target_slot):
		return false
	var attacker: CardInstance = state.board[side][slot]
	attacker.attacks_this_turn += 1
	state.attack_performed.emit(side, slot, target_slot)
	if target_slot < 0:
		var power := CardDuelEffects.strike_power(attacker)
		state.damage_player(MatchState.other_side(side), power)
		_lifesteal(state, side, attacker, power)
		fire_attacked(state, side, attacker)
		return true
	var defender: CardInstance = state.board[MatchState.other_side(side)][target_slot]
	resolve_units(state, side, slot, target_slot, -1, true)
	state._cleanup_dead()
	CardDuelEffects.fire_attack_kill(state, side, attacker, defender)
	fire_attacked(state, side, attacker)
	return true


## 攻撃したときに働く効果(スパーク。GameDesign.md 6章)。戦闘を解決し終えた後、攻撃した駒が砕けていなければ働く。
static func fire_attacked(state: MatchState, side: int, attacker: CardInstance) -> void:
	if state._match_over or attacker.is_dead() or not state.board[side].has(attacker):
		return
	if attacker.effects_for(CardEnums.Trigger.ON_ATTACK).is_empty():
		return
	state._fire(side, attacker, CardEnums.Trigger.ON_ATTACK, {})
	state._cleanup_dead()


## 通常は攻撃側の相手の駒と戦う。`foe_side` を渡すと、その側の駒と戦う(相手の駒どうしを戦わせる同士討ち)。
## `real_attack` は自分の攻撃として戦うとき(攻撃を和らげるフェンサーが働く)。戦わせる効果・同士討ちでは偽。
static func resolve_units(
	state: MatchState, side: int, slot: int, target_slot: int, foe_side := -1, real_attack := false
) -> void:
	if foe_side < 0:
		foe_side = MatchState.other_side(side)
	var attacker: CardInstance = state.board[side][slot]
	var defender: CardInstance = state.board[foe_side][target_slot]
	# **双方に同じ倍率がかかるため、相打ちの対称性は崩れない**(GameDesign.md 27章)。
	# 倍撃(コンボ系カード。GameDesign.md 6章。`strike_power()`)は持っている側だけに掛かるため、
	# clash_damage_multiplier と違い相打ちの対称性を崩す非対称な強化になる。
	var attacker_power := CardDuelEffects.strike_power(attacker) * state.clash_damage_multiplier
	var defender_power := CardDuelEffects.strike_power(defender) * state.clash_damage_multiplier
	# 総量で付く毒砂(ミドル)は、受けた後に見ると反撃で変わった総量で判定してしまう。
	var attacker_poison := attacker.has_keyword(CardEnums.Keyword.POISON)
	var defender_poison := defender.has_keyword(CardEnums.Keyword.POISON)
	if real_attack:
		defender_power = CardDuelEffects.after_recoil_cut(attacker, defender_power)
	var defender_health := defender.health
	var attacker_health := attacker.health
	# 硝子が割れたかどうかは、削られたかどうかでは分からない(どちらも与ダメージ0)。
	# 受ける前の状態を控えておき、消えていたら膜が吸ったものとして知らせる。
	var defender_glass := defender.glass_intact
	var attacker_glass := attacker.glass_intact
	var dealt_to_defender := defender.take_damage(attacker_power)
	var dealt_to_attacker := attacker.take_damage(defender_power)
	if dealt_to_defender > 0:
		state.unit_damaged.emit(foe_side, target_slot, dealt_to_defender)
	elif defender_glass and not defender.glass_intact:
		state.unit_shielded.emit(foe_side, target_slot)
	if dealt_to_attacker > 0:
		state.unit_damaged.emit(side, slot, dealt_to_attacker)
	elif attacker_glass and not attacker.glass_intact:
		state.unit_shielded.emit(side, slot)
	_apply_pierce(state, attacker, foe_side, attacker_power, defender_health, dealt_to_defender)
	_apply_pierce(state, defender, side, defender_power, attacker_health, dealt_to_attacker)
	_lifesteal(state, side, attacker, dealt_to_defender)
	_lifesteal(state, foe_side, defender, dealt_to_attacker)
	if dealt_to_defender > 0 and attacker_poison:
		defender.health = 0
		state.unit_poisoned.emit(foe_side, target_slot)
	if dealt_to_attacker > 0 and defender_poison:
		attacker.health = 0
		state.unit_poisoned.emit(side, slot)
	CardMirrorEffects.note_slayers(attacker, defender)
	# 被弾は毒砂まで解決してから。ここで生きている駒だけが発動できる。
	# 戦闘のダメージだけが、与えてきた相手の駒を運ぶ(パリィ。効果によるダメージは運ばない)。
	state._resolve_damaged(foe_side, defender, dealt_to_defender, {"damager": attacker})
	state._resolve_damaged(side, attacker, dealt_to_attacker, {"damager": defender})
	_fire_dealt(state, side, attacker, dealt_to_defender)
	_fire_dealt(state, foe_side, defender, dealt_to_attacker)
	CardDuelEffects.fire_survived(state, side, attacker)
	CardDuelEffects.fire_survived(state, foe_side, defender)


## 貫通:砂時計の体力を超えた分が相手プレイヤーへ抜ける。
static func _apply_pierce(
	state: MatchState, unit: CardInstance, foe_side: int, power: int, target_health: int, dealt: int
) -> void:
	if dealt <= 0 or not unit.has_keyword(CardEnums.Keyword.PIERCE):
		return
	var excess: int = power - target_health
	if excess > 0:
		state.damage_player(foe_side, excess)


static func _lifesteal(state: MatchState, side: int, unit: CardInstance, amount: int) -> void:
	if amount <= 0 or not unit.has_keyword(CardEnums.Keyword.LIFESTEAL):
		return
	state.heal_player(side, amount)


## 戦闘で相手の砂時計へダメージを与えたときに働く効果(リーチ。汲砂の刻)。生きている駒だけが働く。
static func _fire_dealt(state: MatchState, side: int, unit: CardInstance, dealt: int) -> void:
	if dealt <= 0 or unit.is_dead():
		return
	if not unit.effects_for(CardEnums.Trigger.ON_DEAL_DAMAGE).is_empty():
		state._fire(side, unit, CardEnums.Trigger.ON_DEAL_DAMAGE, {"dealt": dealt})
