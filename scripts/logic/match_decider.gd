class_name MatchDecider
extends RefCounted
## 決着をつけたカードを控える(GameDesign.md 9章「結果の画面」)。
## HPを0にしたダメージの直前に働いたカードを、`MatchState` の信号から拾う。

enum How { NONE, ATTACK, EFFECT, SPELL }

const REASONS := {
	MatchState.EndReason.SURRENDER: "投了で決着",
	MatchState.EndReason.TIMEOUT: "持ち時間切れで決着",
	MatchState.EndReason.SPECIAL_WIN: "特殊勝利",
	MatchState.EndReason.DRAW: "手数の上限に達した",
}
const HOW_REASONS := {
	How.NONE: "%sの効果で決着",
	How.ATTACK: "%sの攻撃で決着",
	How.EFFECT: "%sの効果で決着",
	How.SPELL: "%sで決着",
}

## 決着をつけたカード。投了・時間切れ・疲労・特殊勝利では null のまま。
var card: CardData
var how := How.NONE

var _state: MatchState
var _last: CardData
var _last_how := How.NONE
var _spell: CardData
## 砕けた駒のカード(余砂の出どころ)。鍵は (側, 枠)。
var _fallen := {}


func watch(state: MatchState) -> void:
	_state = state
	state.attack_performed.connect(
		func(side: int, slot: int, _target: int) -> void: _note(_unit_card(side, slot), How.ATTACK)
	)
	state.spell_cast.connect(
		func(_side: int, cast: CardData) -> void:
			_spell = cast
			_note(cast, How.SPELL)
	)
	state.unit_destroyed.connect(
		func(side: int, slot: int, gone: CardData) -> void: _fallen[Vector2i(side, slot)] = gone
	)
	state.effect_struck.connect(
		func(
			side: int, slot: int, _target_side: int, _target: int, _style: int, origin: int
		) -> void:
			_on_effect(side, slot, origin)
	)
	state.effect_struck_many.connect(
		func(side: int, slot: int, _targets: Array, _style: int, origin: int) -> void:
			_on_effect(side, slot, origin)
	)
	state.fatigue_damage.connect(func(_side: int, _amount: int) -> void: _note(null, How.NONE))
	state.hp_changed.connect(_on_hp_changed)


## 決着の要因の1行。
func reason(state: MatchState) -> String:
	if REASONS.has(state.end_reason):
		return REASONS[state.end_reason]
	if state.finished_by_fatigue:
		return "疲労で決着"
	if card == null:
		return "HPが0になって決着"
	return HOW_REASONS[how] % card.display_name


## 結果の場面に立てる器。決着をつけたカードが器でなければ、勝った側の場でいちばん砂の多い駒。
func stands_for(state: MatchState) -> CardData:
	if card != null and not card.is_spell:
		return card
	var best: CardInstance = null
	var side := state.winner if state.winner >= 0 else MatchState.Side.A
	for unit: CardInstance in state.units(side):
		if best == null or unit.health + unit.attack > best.health + best.attack:
			best = unit
	return best.data if best != null else CardLibrary.find_by_id(SandPalette.DEFAULT_KEY)


func _on_effect(side: int, slot: int, origin: int) -> void:
	match origin:
		CardEnums.EffectOrigin.UNIT:
			_note(_unit_card(side, slot), How.EFFECT)
		CardEnums.EffectOrigin.DEATH:
			_note(_fallen.get(Vector2i(side, slot)), How.EFFECT)
		_:
			_note(_spell, How.SPELL)


func _on_hp_changed(_side: int, new_hp: int) -> void:
	if new_hp <= 0 and card == null:
		card = _last
		how = _last_how


func _note(source: CardData, kind: How) -> void:
	_last = source
	_last_how = kind


func _unit_card(side: int, slot: int) -> CardData:
	if slot < 0:
		return null
	var unit: CardInstance = _state.board[side][slot]
	return unit.data if unit != null else null
