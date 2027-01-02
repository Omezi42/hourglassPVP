class_name CardFlockEffects
extends RefCounted
## シープの固有効果(GameDesign.md 6章「山札へカードを加える効果」)。
## 同じカードを出した回数で大きくなり、次の1枚を自分の山札の上のほうへ加える。

const TYPES := [
	CardEnums.EffectType.ADD_TOTAL_PER_SAME_PLAYED,
	CardEnums.EffectType.ADD_CARD_NEAR_DECK_TOP,
]
## CPUの見積もり。総量1の値打ちと、次に引く札の1枚が替わる値打ち(手札は増えないため小さい)。
const TOTAL_VALUE := 2.0
const DECK_VALUE := 0.5

var _state: MatchState
var _resolver: CardEffectResolver


func _init(state: MatchState, resolver: CardEffectResolver) -> void:
	_state = state
	_resolver = resolver


static func handles(effect_type: int) -> bool:
	return TYPES.has(effect_type)


## 場に出た砂時計を数える。設置効果を解決した後に呼ばれるので、設置効果から見た数に自分は入らない。
static func note_entered(state: MatchState, side: int, unit: CardInstance) -> void:
	var counts: Dictionary = state.entered_counts.get_or_add(side, {})
	var id: String = unit.data.id
	counts[id] = int(counts.get(id, 0)) + 1


static func entered_count(state: MatchState, side: int, card_id: String) -> int:
	return int(state.entered_counts.get(side, {}).get(card_id, 0))


func apply(
	side: int,
	unit: CardInstance,
	effect: CardEffectData,
	_hint: Dictionary,
	from_slot: int,
	origin: int
) -> void:
	match effect.effect_type:
		CardEnums.EffectType.ADD_TOTAL_PER_SAME_PLAYED:
			var amount := entered_count(_state, side, unit.data.id) * effect.value
			if amount > 0:
				_resolver._strike(
					side, from_slot, side, from_slot, CardEnums.EffectVisualStyle.DESCEND, origin
				)
				unit.health += amount
		CardEnums.EffectType.ADD_CARD_NEAR_DECK_TOP:
			var card := CardLibrary.find_by_id(effect.card_id)
			if card == null:
				return
			_resolver._strike(side, from_slot, side, -1, CardEnums.EffectVisualStyle.PULSE, origin)
			var pile: Array = _state.deck[side]
			pile.insert(_state._rng.randi_range(0, mini(effect.value - 1, pile.size())), card)
			_state._deck_exhausted[side] = false
			_state.hand_changed.emit(side)


## CPUの見積もり。出したカードの id は効果から引けないため、加える札(自分自身)の id を持つ効果の側で数を見る。
static func cpu_value(state: MatchState, side: int, effect: CardEffectData) -> float:
	if effect.effect_type == CardEnums.EffectType.ADD_CARD_NEAR_DECK_TOP:
		return DECK_VALUE + entered_count(state, side, effect.card_id) * TOTAL_VALUE
	return 0.0
