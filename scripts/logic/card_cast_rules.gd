class_name CardCastRules
extends RefCounted
## 墓地を読む効果と「撃てる砂術か」の判定(すべて static)。盤面を書き換えない読み取りだけを持つ。

## 対局中の写し詠みの札の文に添える、いま撃ち直す砂術(GameDesign.md 6章)。
const RECAST_NOTE := "(いま撃ち直すのは%s)"


## 墓地から選べる位置(GameDesign.md 6章「墓地を読む効果」)。`spells` が偽なら砂時計
## (トークンは選べない)、真なら砂術だけを選べる。
static func grave_choices(state: MatchState, side: int, spells := false) -> Array[int]:
	var found: Array[int] = []
	for index in state.graveyard[side].size():
		var card: CardData = state.graveyard[side][index]
		if card.is_spell == spells and not card.is_token:
			found.append(index)
	return found


## 墓地から砂術を選ぶ効果か(アーカイブ)。
static func picks_spell(effect: CardEffectData) -> bool:
	return effect != null and effect.effect_type == CardEnums.EffectType.RECOVER_SPELL_FROM_GRAVE


## 墓地にある砂時計の数(トークンを含む。砂術は含まない)。
static func grave_unit_count(state: MatchState, side: int) -> int:
	var count := 0
	for card in state.graveyard[side]:
		if not (card as CardData).is_spell:
			count += 1
	return count


## 墓地にある砂術の数(GameDesign.md 6章「墓地を読む効果」)。
static func grave_spell_count(state: MatchState, side: int) -> int:
	return state.graveyard[side].size() - grave_unit_count(state, side)


static func best_grave_choice(state: MatchState, side: int, spells := false) -> int:
	var best := -1
	for index in grave_choices(state, side, spells):
		if best < 0 or state.graveyard[side][index].cost >= state.graveyard[side][best].cost:
			best = index
	return best


## 撃てる砂術か(GameDesign.md 6章「撃つ条件のある砂術」)。自分の駒を払う砂術は払う駒が、
## 蘇生の砂術は選べる砂時計と空き枠がいるときだけ撃てる。写し詠みは撃ち直す砂術が撃てるときだけ撃てる。
static func castable(state: MatchState, side: int, card: CardData) -> bool:
	for effect in card.effects_for(CardEnums.Trigger.ON_PLAY):
		if (
			not CardTurncoatEffects.castable(state, side, effect)
			or not CardMirrorEffects.castable(state, side, effect)
			or not CardDuelEffects.castable(state, side, effect)
		):
			return false
		match effect.effect_type:
			CardEnums.EffectType.RECAST_SPELL:
				var source := recast_source(state, side)
				if source == null or not castable(state, side, source):
					return false
			CardEnums.EffectType.DESTROY_UNIT:
				if (
					effect.target == CardEnums.EffectTarget.ALLY_UNIT
					and state.units(side).is_empty()
				):
					return false
			CardEnums.EffectType.REVIVE_FROM_GRAVE:
				if grave_choices(state, side).is_empty() or state.empty_slots(side).is_empty():
					return false
			CardEnums.EffectType.PLAY_DECK_TOP:
				if state.deck[side].is_empty():
					return false
			CardEnums.EffectType.DESTROY_AND_REPEAT_DEATH:
				if not state.units(side).any(
					func(unit: CardInstance) -> bool:
						return CardEffectResolver.eligible_target(unit, effect)
				):
					return false
	return true


## クレッシェンドの与えるダメージ。札の値に、このターン自分の砂時計が反転した回数を足す。
static func flip_damage(state: MatchState, side: int, effect: CardEffectData) -> int:
	return effect.value + int(state.flips_this_turn.get(side, 0))


## 対局中に見せる札の文。反転の回数で伸びるダメージは、札の「%dダメージ」をいまの値へ置き換える
## (数えながら遊ばせないため。GameDesign.md 6章)。写し詠みには、いま撃ち直す砂術を添える。
static func live_rules_text(state: MatchState, side: int, card: CardData) -> String:
	var text := card.rules_text
	if _recasts(card):
		var source := recast_source(state, side)
		if source != null:
			text += RECAST_NOTE % source.display_name
	text += CardPourSandEffects.live_note(state, side, card)
	for effect in card.effects_for(CardEnums.Trigger.ON_PLAY):
		if effect.effect_type == CardEnums.EffectType.DAMAGE_PLAYER_PLUS_FLIPS:
			text = text.replace(
				"%dダメージ" % effect.value, "%dダメージ" % flip_damage(state, side, effect)
			)
	return text


## 撃ち直す砂術(GameDesign.md 6章「墓地の砂術を撃ち直す効果」)。墓地でいちばん新しい砂術のうち、
## 撃ち直す効果を持たないもの。無ければ null。
static func recast_source(state: MatchState, side: int) -> CardData:
	var pile: Array = state.graveyard[side]
	for index in range(pile.size() - 1, -1, -1):
		var card: CardData = pile[index]
		if card.is_spell and not _recasts(card):
			return card
	return null


static func _recasts(card: CardData) -> bool:
	return card.effects_for(CardEnums.Trigger.ON_PLAY).any(
		func(effect: CardEffectData) -> bool:
			return effect.effect_type == CardEnums.EffectType.RECAST_SPELL
	)


## 撃ったときに実際に効果を起こす札。写し詠みなら撃ち直す砂術、それ以外はその札自身。
## 対象の選び方・墓地からの選び方は、この札の効果で決める。
static func acting_card(state: MatchState, side: int, card: CardData) -> CardData:
	if card == null or not _recasts(card):
		return card
	var source := recast_source(state, side)
	return source if source != null else card


## 出したときに墓地から1枚を選ばせる効果(レリック・目覚めの砂・アーカイブ)。無ければ null。
static func grave_choice_effect(card: CardData) -> CardEffectData:
	for effect in card.effects_for(CardEnums.Trigger.ON_PLAY):
		var picks := (
			effect.effect_type == CardEnums.EffectType.RECOVER_FROM_GRAVE
			or effect.effect_type == CardEnums.EffectType.REVIVE_FROM_GRAVE
			or effect.effect_type == CardEnums.EffectType.RECOVER_SPELL_FROM_GRAVE
		)
		if picks and effect.target != CardEnums.EffectTarget.SELF:
			return effect
	return null
