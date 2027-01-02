class_name CardEffectPlan
extends RefCounted
## 能力の実演の台本(GameDesign.md 9章)。カード1枚のキーワードと効果のトリガーから
## 「どんな局面で何を指すか」を組む。盤面と演出は本物の対局画面(`CardEffectPreview`)が出す。
##
## **台本はカードごとに書かない。**トリガーとキーワードの種類から自動で組むため、
## カードを足しても台本を書き足す作業が発生しない。対象を選ぶ効果は CPU と同じ選び方を使う。

enum Kind {
	PLAY,
	CAST,
	FLIP,
	DEATH,
	TURN_END,
	DAMAGED,
	ALLY_DEATH,
	ENEMY_FLIP,
	STRIKE,
	DOUBLE,
	GUARD,
	RUSH,
	ENEMY_DRAW,
	BYPASS,
	OWN_SPELL,
	SPELL_DISCOUNT,
	FLIP_ECHO,
	HP_LOST,
	ALLY_ENTER,
	FOE_ENTER,
	FOE_SPELL,
	FOE_RAISED,
	DECK_TOP,
}

## 実演の駒を置く枠。中央寄りに置き、両隣に味方と相手の駒が並ぶようにする。
const SUBJECT_SLOT := 2
const ALLY_SLOT := 1
## 相手の駒。殴られ役(小さい)と、殴り返して倒す役(大きい)。[id, 体力, 攻撃力]
const FOE_TARGET := ["grain", 2, 1]
## 体力と攻撃力を違う数にする(同じだと、入れ替える効果で数字が動かない)。
const FOE_HEAVY := ["lock", 5, 3]
## 一撃では倒れず、殴り返さない殴られ役(かならず砕く語・ダメージが増える語の実演)。粒の数で付く語は、反撃で
## 粒が減ると消える。[id, 体力, 攻撃力]
const FOE_STURDY := ["lock", 8, 0]
const FOE_TARGET_SLOT := 2
const FOE_HEAVY_SLOT := 3
const ALLY := ["sand", 4, 1]
## 余砂を持つ味方(余砂をもう一度発動する効果の実演)。[id, 体力, 攻撃力]
const DEATH_ALLY := ["amphora", 4, 1]
## 殴られると1枚引く相手の駒(相手のドローに反応する効果の実演)。[id, 体力, 攻撃力]
const FOE_DRAWER := ["crack", 3, 0]
## 反転トリガーを2回にする効果の実演で返す味方(反転:相手プレイヤーに2ダメージ)。[id, 体力, 攻撃力]
const FLIP_ALLY := ["wheel", 2, 4]
## 後から出す駒を置く枠。
const FREE_SLOT := 3
const FOE_FREE_SLOT := 1
## 相手の砂を上へ戻す札(相手の砂が戻ったときに働く効果の実演で出す)。
const RAISER_ID := "bucket"
## 相手の駒を足す枠。
const EXTRA_FOE_SLOTS := [0, 4]
## レジェンドの実演で総量の違う味方を置く枠。
const SMALL_ALLY_SLOT := 0
const BIG_ALLY_SLOT := 4
## 条件付きの効果(コンボ系)の対象を置く枠。
const MATCH_SLOT := 4
## 墓地を使う効果のための砂時計。
const GRAVE_IDS := ["sand", "grain"]
## 墓地に積む撃ち終えた砂術の枚数。数える効果(グリモア)が1点で終わらない実演にする。
const GRAVE_SPELLS := 3
## 場に出した数を数える効果(シープ)の実演で、先に出しておいた数。
const ENTERED_BEFORE := 2
const HAND_FILLER := ["sand", "grain"]
const FULL_MANA := MatchState.MAX_MANA
## ドーンの実演で出す前の最大マナ(上限未満)。
const DAWN_START_MAX_MANA := 3
## HPを反転する効果でも決着しない値にしておく(MatchState.INITIAL_HP = 24)。
const OWN_HP := 14
const FOE_HP := 18
## 殴り合う実演で、実演の駒が反撃で倒れずに残る体力。
const SURVIVE_HEALTH := 3
## 自分の砂を上へ戻す効果の実演で、あらかじめ落としておく砂(戻る様子が見えるように)。
const FALLEN_FOR_RAISE := 2

const STRIKE_KEYWORDS := [
	CardEnums.Keyword.GLASS,
	CardEnums.Keyword.PIERCE,
	CardEnums.Keyword.POISON,
	CardEnums.Keyword.LIFESTEAL,
	CardEnums.Keyword.DAMAGE_BOOST,
]
const TRIGGER_KINDS := {
	CardEnums.Trigger.ON_FLIP: Kind.FLIP,
	CardEnums.Trigger.ON_DEATH: Kind.DEATH,
	CardEnums.Trigger.ON_TURN_END: Kind.TURN_END,
	CardEnums.Trigger.ON_DAMAGED: Kind.DAMAGED,
	CardEnums.Trigger.ON_ALLY_DEATH: Kind.ALLY_DEATH,
	CardEnums.Trigger.ON_ENEMY_FLIP: Kind.ENEMY_FLIP,
	CardEnums.Trigger.ON_ENEMY_DRAW: Kind.ENEMY_DRAW,
	CardEnums.Trigger.ON_OWN_SPELL: Kind.OWN_SPELL,
	CardEnums.Trigger.ON_ATTACK: Kind.STRIKE,
	CardEnums.Trigger.ON_OWN_HP_LOST: Kind.HP_LOST,
	CardEnums.Trigger.ON_DEAL_DAMAGE: Kind.STRIKE,
	CardEnums.Trigger.ON_ATTACK_KILL: Kind.STRIKE,
	CardEnums.Trigger.ON_COMBAT_SURVIVE: Kind.STRIKE,
	CardEnums.Trigger.ON_ALLY_ENTER: Kind.ALLY_ENTER,
	CardEnums.Trigger.ON_FOE_ENTER: Kind.FOE_ENTER,
	CardEnums.Trigger.ON_FOE_SPELL: Kind.FOE_SPELL,
	CardEnums.Trigger.ON_FOE_SAND_RAISED: Kind.FOE_RAISED,
}
## 場や手札にあるあいだ働く能力(`CardData` の項目)を見せる段。
const PASSIVE_KINDS := {
	"allies_ignore_guard": Kind.BYPASS,
	"ally_spell_cost_down": Kind.SPELL_DISCOUNT,
	"ally_flip_triggers_twice": Kind.FLIP_ECHO,
	"still_while_outnumbered": Kind.TURN_END,
	"attack_recoil_cut": Kind.STRIKE,
	"plays_deck_top": Kind.DECK_TOP,
	"ally_cost_down_at_full_mana": Kind.ALLY_ENTER,
	"foe_cost_up": Kind.FOE_ENTER,
	"cost_down_low_hp": Kind.PLAY,
}
## 手札から出す段。ほかの段は、実演の駒を場に置いて始める。
const FROM_HAND_KINDS := [Kind.PLAY, Kind.CAST, Kind.RUSH]
## 砂術のコストを下げる効果の実演で撃つ砂術(コスト2・対象を取らない)。
const DISCOUNT_SPELL_ID := "grit_rain"
## 自分の砂術に反応する効果の実演で撃つ砂術(対象を取らない)。
const SPELL_ID := "shot"


## 実演の段。キーワード → 効果のトリガーの順に1段ずつ。何も持たなければ「出してターンを終える」1段。
static func kinds(card: CardData) -> Array[int]:
	var found: Array[int] = []
	if card.is_spell:
		found.append(Kind.CAST)
		return found
	for keyword in card.keywords:
		var kind := keyword_kind(keyword)
		if kind >= 0 and not found.has(kind):
			found.append(kind)
	if card.conditional_keyword >= 0 and not found.has(Kind.STRIKE):
		found.append(Kind.STRIKE)
	for ability: String in PASSIVE_KINDS:
		if bool(card.get(ability)) and not found.has(PASSIVE_KINDS[ability]):
			found.append(PASSIVE_KINDS[ability])
	if card.quick_while_foe_hp_at_most >= 0 and not found.has(Kind.RUSH):
		found.append(Kind.RUSH)
	for effect in card.effects:
		if effect == null:
			continue
		var kind := trigger_kind(effect.trigger)
		if not found.has(kind):
			found.append(kind)
	if found.is_empty():
		found.append(Kind.PLAY)
	return found


## そのトリガーの効果を見せる段。設置は「出す」段。
static func trigger_kind(trigger: int) -> int:
	return int(TRIGGER_KINDS.get(trigger, Kind.PLAY))


## そのキーワードを見せる段。見せる動きを持たない語は -1。
static func keyword_kind(keyword: int) -> int:
	if STRIKE_KEYWORDS.has(keyword):
		return Kind.STRIKE
	match keyword:
		CardEnums.Keyword.DOUBLE_STRIKE:
			return Kind.DOUBLE
		CardEnums.Keyword.GUARD:
			return Kind.GUARD
		CardEnums.Keyword.QUICK:
			return Kind.RUSH
		CardEnums.Keyword.STILL:
			return Kind.TURN_END
	return -1


## 局面を組み、指す手を順に返す。`state` は開始済みの対局で、盤面・手札・墓地・マナを差し替える。
static func stage(state: MatchState, side: int, card: CardData, kind: int) -> Array[Dictionary]:
	var foe := MatchState.other_side(side)
	_reset(state, side, card)
	var subject: CardInstance = null
	if not kind in FROM_HAND_KINDS:
		var total := _demo_total(card)
		var health := _subject_health(card, total, kind)
		subject = _place(state, side, SUBJECT_SLOT, card, health, total - health)
	_place_condition_match(state, side, card, subject)
	state._refresh_held_keywords()
	var actions: Array[Dictionary] = []
	match kind:
		Kind.CAST:
			actions.append(MatchAction.cast(side, 0, _target(state, side, card)))
			actions.append_array(_use_gained(side, card))
		Kind.PLAY:
			if _has_effect(card, CardEnums.EffectType.RESET_FLIP):
				actions.append(MatchAction.flip(side, ALLY_SLOT))
			actions.append(MatchAction.play(side, 0, SUBJECT_SLOT, _target(state, side, card)))
			actions.append_array(_use_gained(side, card))
			if card.effects.is_empty():
				actions.append(MatchAction.end_turn(side))
		Kind.RUSH:
			actions.append(MatchAction.play(side, 0, SUBJECT_SLOT, _target(state, side, card)))
			# 初期攻撃力が無い駒は出してもまだ殴れない(砂が落ちて初めて殴れる)。
			if card.initial_attack > 0:
				actions.append(MatchAction.attack(side, SUBJECT_SLOT, FOE_TARGET_SLOT))
			else:
				actions.append(MatchAction.end_turn(side))
		Kind.FLIP:
			actions.append(MatchAction.flip(side, SUBJECT_SLOT))
		Kind.TURN_END:
			actions.append(MatchAction.end_turn(side))
		Kind.ENEMY_FLIP:
			state.flip_right_remaining[side] = 1
			actions.append(MatchAction.flip_right(side, foe, FOE_TARGET_SLOT))
		Kind.BYPASS:
			# 相手の重い駒に守護を持たせ、その後ろの駒を殴って見せる。
			state.board[foe][FOE_HEAVY_SLOT].grant_keyword(CardEnums.Keyword.GUARD)
			actions.append(MatchAction.attack(side, SUBJECT_SLOT, FOE_TARGET_SLOT))
		Kind.ENEMY_DRAW:
			_place(state, foe, FOE_TARGET_SLOT, _card(FOE_DRAWER[0]), FOE_DRAWER[1], FOE_DRAWER[2])
			actions.append(MatchAction.attack(side, ALLY_SLOT, FOE_TARGET_SLOT))
		Kind.OWN_SPELL:
			state.hand[side].insert(0, _card(SPELL_ID))
			actions.append(MatchAction.cast(side, 0))
		Kind.SPELL_DISCOUNT:
			# 下がった後のコストちょうどのマナにして、下がったから撃てる様子を見せる。
			var spell := _card(DISCOUNT_SPELL_ID)
			state.hand[side].insert(0, spell)
			state.mana[side] = state.play_cost(side, spell)
			actions.append(MatchAction.cast(side, 0))
		Kind.ALLY_ENTER:
			state.hand[side].insert(0, _card(ALLY[0]))
			actions.append(MatchAction.play(side, 0, FREE_SLOT))
		Kind.FOE_ENTER:
			state.hand[foe].insert(0, _card(ALLY[0]))
			actions.append(MatchAction.end_turn(side))
			actions.append(MatchAction.play(foe, 0, FOE_FREE_SLOT))
		Kind.FOE_SPELL:
			state.hand[foe].insert(0, _card(SPELL_ID))
			actions.append(MatchAction.end_turn(side))
			actions.append(MatchAction.cast(foe, 0))
		Kind.FOE_RAISED:
			var raiser := _card(RAISER_ID)
			state.hand[side].insert(0, raiser)
			actions.append(MatchAction.play(side, 0, FREE_SLOT, _target(state, side, raiser)))
		Kind.DECK_TOP:
			# 手札を空にして、山札から出たことが枚数で分かるようにする。手札の枚数と同じ位置(ここでは0)が
			# 山札の一番上を指す(`MatchDeckTop.playable_hand()`)。
			state.hand[side].clear()
			state.deck[side].push_front(_card(ALLY[0]))
			actions.append(MatchAction.play(side, 0, FREE_SLOT))
		Kind.FLIP_ECHO:
			_place(state, side, ALLY_SLOT, _card(FLIP_ALLY[0]), FLIP_ALLY[1], FLIP_ALLY[2])
			actions.append(MatchAction.flip(side, ALLY_SLOT))
		Kind.HP_LOST:
			# 相手の駒に本体を殴らせて、自分のHPが減る様子を見せる。
			actions.append(MatchAction.end_turn(side))
			actions.append(MatchAction.attack(foe, FOE_TARGET_SLOT, -1))
		Kind.ALLY_DEATH:
			state.board[side][ALLY_SLOT].health = 1
			actions.append(MatchAction.attack(side, ALLY_SLOT, FOE_HEAVY_SLOT))
		Kind.DEATH:
			# 相手の番に殴られる駒は、ターン終わりの1粒で先に崩れないよう1粒ぶん多く残す。
			if not state.can_attack(side, SUBJECT_SLOT, FOE_HEAVY_SLOT):
				subject.health += 1
				subject.attack = maxi(subject.attack - 1, 0)
			actions.append_array(_be_struck(state, side, FOE_HEAVY_SLOT))
		Kind.DAMAGED, Kind.GUARD:
			actions.append_array(_be_struck(state, side, FOE_TARGET_SLOT))
		Kind.STRIKE, Kind.DOUBLE:
			if _needs_sturdy_foe(card):
				_place(
					state, foe, FOE_TARGET_SLOT, _card(FOE_STURDY[0]), FOE_STURDY[1], FOE_STURDY[2]
				)
			if not state.can_attack(side, SUBJECT_SLOT, FOE_TARGET_SLOT):
				actions.append_array(_be_struck(state, side, FOE_TARGET_SLOT))
			else:
				actions.append(MatchAction.attack(side, SUBJECT_SLOT, FOE_TARGET_SLOT))
				if kind == Kind.DOUBLE or _has_effect(card, CardEnums.EffectType.REFRESH_ATTACK):
					# 2回目は殴り返されない本体へ(駒を殴ると相打ちで砕け、2回殴ったことが残らない)。
					actions.append(MatchAction.attack(side, SUBJECT_SLOT, -1))
	return actions


static func _reset(state: MatchState, side: int, card: CardData) -> void:
	var foe := MatchState.other_side(side)
	for s in [side, foe]:
		for slot in MatchState.BOARD_SIZE:
			state.board[s][slot] = null
		state.mana[s] = FULL_MANA
		state.max_mana[s] = FULL_MANA
	state.hp[side] = OWN_HP
	state.hp[foe] = FOE_HP
	state.current_turn = side
	var hand: Array = [card]
	var grave: Array = []
	for id in HAND_FILLER:
		hand.append(CardLibrary.find_by_id(id))
	for id in GRAVE_IDS:
		grave.append(CardLibrary.find_by_id(id))
	# 墓地の砂術を戻す・数えるカード(アーカイブ・グリモア)のため、撃ち終えた砂術も積んでおく。
	for _i in GRAVE_SPELLS:
		grave.append(_card(SPELL_ID))
	state.hand[side] = hand
	state.graveyard[side] = grave
	# 山札から砂術を探すカード(砂占い)は、探す先の砂術を山札に1枚置く(空振りの実演にしない)。
	if _has_effect(card, CardEnums.EffectType.TUTOR_SPELL):
		state.deck[side].push_front(_card(SPELL_ID))
	# ほかに出した数で大きくなるカード(シープ)は、既に何体か出した後の場面にする。
	if _has_effect(card, CardEnums.EffectType.ADD_TOTAL_PER_SAME_PLAYED):
		state.entered_counts[side] = {card.id: ENTERED_BEFORE}
	_place(state, side, ALLY_SLOT, _card(ALLY[0]), ALLY[1], ALLY[2])
	_place(state, foe, FOE_TARGET_SLOT, _card(FOE_TARGET[0]), FOE_TARGET[1], FOE_TARGET[2])
	_place(state, foe, FOE_HEAVY_SLOT, _card(FOE_HEAVY[0]), FOE_HEAVY[1], FOE_HEAVY[2])


## 殴られる実演。自分から殴れるなら殴り返しを受け、殴れない駒は相手の番に殴られる。
static func _be_struck(state: MatchState, side: int, foe_slot: int) -> Array[Dictionary]:
	var foe := MatchState.other_side(side)
	if state.can_attack(side, SUBJECT_SLOT, foe_slot):
		return [MatchAction.attack(side, SUBJECT_SLOT, foe_slot)]
	return [MatchAction.end_turn(side), MatchAction.attack(foe, foe_slot, SUBJECT_SLOT)]


## 実演の駒の総量。条件付きのキーワードを持つ駒は、条件を満たす総量で置く。
static func _demo_total(card: CardData) -> int:
	if card.conditional_keyword >= 0 and card.conditional_keyword_total > 0:
		return card.conditional_keyword_total
	return card.total_sand


## 効果でできるようになったこと(すぐ攻撃する・もう一度反転する)を、続けてして見せる手。
static func _use_gained(side: int, card: CardData) -> Array[Dictionary]:
	if _has_effect(card, CardEnums.EffectType.RESET_FLIP):
		return [MatchAction.flip(side, ALLY_SLOT)]
	if _has_effect(card, CardEnums.EffectType.LIFT_SUMMON_LIMIT):
		return [MatchAction.attack(side, ALLY_SLOT, -1)]
	if _has_effect(card, CardEnums.EffectType.RUSH_FOE_ONLY):
		return [MatchAction.attack(side, ALLY_SLOT, FOE_TARGET_SLOT)]
	return []


static func _has_effect(card: CardData, effect_type: int) -> bool:
	return card.effects.any(
		func(effect: CardEffectData) -> bool:
			return effect != null and effect.effect_type == effect_type
	)


## 小さい相手ではどのみち砕けて、語の働きが見えない札か(かならず砕く・ダメージが増える)。
static func _needs_sturdy_foe(card: CardData) -> bool:
	for keyword: int in [CardEnums.Keyword.POISON, CardEnums.Keyword.DAMAGE_BOOST]:
		if card.has_keyword(keyword) or card.conditional_keyword == keyword:
			return true
	return false


## 実演の駒の体力。倒れる実演は1、殴り合う実演は反撃に耐える分を残し、残りを攻撃力へ落とす。
static func _subject_health(card: CardData, total: int, kind: int) -> int:
	if kind == Kind.DEATH:
		return 1
	if kind == Kind.FLIP:
		# 攻撃力0のまま返すと砕けるため、体力より少なく落としておく。
		return total - floori((total - 1) / 2.0)
	var struck := mini(total, maxi(SURVIVE_HEALTH, total - FOE_TARGET[1] - 2))
	if kind in [Kind.STRIKE, Kind.DOUBLE, Kind.BYPASS]:
		# 自分から殴って見せる段では、小さい駒にも攻撃力を1は残す。
		return clampi(struck, 1, maxi(total - 1, 1))
	if kind in [Kind.DAMAGED, Kind.GUARD]:
		return struck
	var fallen := card.initial_attack
	if _raises_own_sand(card):
		fallen = maxi(fallen, FALLEN_FOR_RAISE)
	return maxi(total - fallen, 1)


static func _raises_own_sand(card: CardData) -> bool:
	for effect in card.effects:
		if (
			effect != null
			and effect.effect_type == CardEnums.EffectType.RAISE_SAND
			and effect.target == CardEnums.EffectTarget.SELF
		):
			return true
	return false


## 条件付きの効果が働くよう、条件どおりの駒を置く(コンボ系。GameDesign.md 6章)。
static func _place_condition_match(
	state: MatchState, side: int, card: CardData, subject: CardInstance
) -> void:
	var foe := MatchState.other_side(side)
	if card.quick_while_foe_hp_at_most >= 0:
		state.hp[foe] = card.quick_while_foe_hp_at_most
	if card.cost_down_low_hp > 0:
		state.hp[side] = card.cost_down_hp_threshold
	# 数を比べる能力は、実演の駒が場に出た後の数で比べる。
	var own_count := state.units(side).size() + (1 if subject == null else 0)
	if card.still_while_outnumbered:
		_crowd(state, foe, own_count + 1)
	for effect in card.effects:
		if effect == null or effect.condition_scope == CardEnums.ConditionScope.NONE:
			continue
		var need := maxi(effect.condition_total, 1)
		match effect.condition_scope:
			CardEnums.ConditionScope.SELF:
				if subject != null:
					subject.health = maxi(need - subject.attack, 1)
			CardEnums.ConditionScope.ANY_ALLY:
				state.board[side][ALLY_SLOT].health = need
				state.board[side][ALLY_SLOT].attack = 0
			CardEnums.ConditionScope.ENEMY_OUTNUMBERS:
				pass  # 基本の盤面で相手の駒が味方より多い。
			CardEnums.ConditionScope.ENEMY_LEADS_BY:
				_crowd(state, foe, own_count + need)
			CardEnums.ConditionScope.TARGET_IS_STILL:
				_place(state, foe, MATCH_SLOT, _card(ALLY[0]), ALLY[1], ALLY[2])
				for slot: int in [FOE_HEAVY_SLOT, MATCH_SLOT]:
					state.board[foe][slot].grant_keyword(CardEnums.Keyword.STILL)
			CardEnums.ConditionScope.OWN_HP_BELOW_FOE:
				pass  # 基本の盤面で自分のHPは相手より少ない。
			CardEnums.ConditionScope.OWN_HP_AT_MOST:
				state.hp[side] = need
			CardEnums.ConditionScope.OWN_MANA_AT_LEAST:
				pass  # 実演のマナは満タンで、残りは条件を満たす。
			CardEnums.ConditionScope.OWN_GRAVE_AT_LEAST:
				for i in need:
					state.graveyard[side].append(_card(ALLY[0]))
			CardEnums.ConditionScope.TARGET_HAS_DEATH_EFFECT:
				_place(state, side, ALLY_SLOT, _card(DEATH_ALLY[0]), DEATH_ALLY[1], DEATH_ALLY[2])
			CardEnums.ConditionScope.ATTACK_OVER_HEALTH:
				_place(state, foe, MATCH_SLOT, _card(FOE_TARGET[0]), 1, 2)
				_place(state, side, MATCH_SLOT, _card(ALLY[0]), 1, 2)
			_:
				_place(state, foe, MATCH_SLOT, _card(FOE_TARGET[0]), need, 0)
				_place(state, side, MATCH_SLOT, _card(ALLY[0]), need, 0)
	_stage_effect_type(state, side, card)


## 相手の駒を `count` 体まで増やす。
static func _crowd(state: MatchState, foe: int, count: int) -> void:
	for slot: int in EXTRA_FOE_SLOTS + [FOE_FREE_SLOT]:
		if state.units(foe).size() >= count:
			return
		if state.board[foe][slot] == null:
			_place(state, foe, slot, _card(FOE_TARGET[0]), FOE_TARGET[1], FOE_TARGET[2])


## 基本の盤面では何も起きない固有効果(GameDesign.md 6章)が、働いて見える盤面にする。
static func _stage_effect_type(state: MatchState, side: int, card: CardData) -> void:
	var foe := MatchState.other_side(side)
	for effect in card.effects:
		if effect == null:
			continue
		match effect.effect_type:
			CardEnums.EffectType.DESTROY_RANDOM_BY_EXCESS:
				# 相手4体・自分2体(実演の駒を含む)にして、2体壊れて数がそろうところを見せる。
				for slot in EXTRA_FOE_SLOTS:
					_place(state, foe, slot, _card(FOE_TARGET[0]), FOE_TARGET[1], FOE_TARGET[2])
			CardEnums.EffectType.RAISE_MAX_MANA_TO_CAP:
				# 最大マナが上限だと効果が出ないため、上限より低くして出す(ドーン)。
				state.max_mana[side] = DAWN_START_MAX_MANA
			CardEnums.EffectType.GAIN_MAX_MANA:
				state.max_mana[side] = FULL_MANA - 1
				state.mana[side] = FULL_MANA - 1
			CardEnums.EffectType.WIN_IF_DECK_EMPTY:
				state.deck[side].clear()
			CardEnums.EffectType.PEEK_KEEP_OR_MILL:
				# 使い道の無い札を一番上に置き、墓地へ送るところを見せる。
				state.deck[side].push_front(_card(FOE_TARGET[0]))
			CardEnums.EffectType.COPY_FOE_TRAITS:
				# 写せる語を、相手の駒に持たせておく。
				for foe_unit in state.units(foe):
					foe_unit.grant_keyword(CardEnums.Keyword.GUARD)
			CardEnums.EffectType.LIFT_SUMMON_LIMIT, CardEnums.EffectType.RUSH_FOE_ONLY:
				# 出したばかりの味方が、すぐ攻撃できるようになるところを見せる。
				state.board[side][ALLY_SLOT].summoned_this_turn = true
			CardEnums.EffectType.SET_TOTAL:
				# 総量の小さい味方と大きい味方を並べ、両方が5にそろうところを見せる。
				_place(state, side, SMALL_ALLY_SLOT, _card(FOE_TARGET[0]), 1, 1)
				_place(state, side, BIG_ALLY_SLOT, _card(FOE_HEAVY[0]), 3, 5)
			CardEnums.EffectType.SWAP_STATS:
				# 自分以外をすべて返す(アイオーン)。攻撃力0の相手の駒が砕けるところも見せる。
				if effect.target == CardEnums.EffectTarget.ALL_OTHER_UNITS:
					_place(state, foe, EXTRA_FOE_SLOTS[0], _card(FOE_TARGET[0]), 2, 0)


## 対象を選ぶ効果の指定。CPU と同じ選び方を使う(実演だけの選び方を持たない)。
static func _target(state: MatchState, side: int, card: CardData) -> Dictionary:
	return CardCpuStrategy.new()._effect_target(state, side, card)


static func _place(
	state: MatchState, side: int, slot: int, card: CardData, health: int, attack := -1
) -> CardInstance:
	var unit := CardInstance.new(card)
	unit.health = maxi(health, 1)
	unit.attack = attack if attack >= 0 else maxi(card.total_sand - unit.health, 0)
	unit.summoned_this_turn = false
	unit.attacks_this_turn = 0
	unit.flipped_this_turn = false
	state.board[side][slot] = unit
	return unit


static func _card(id: String) -> CardData:
	return CardLibrary.find_by_id(id)
