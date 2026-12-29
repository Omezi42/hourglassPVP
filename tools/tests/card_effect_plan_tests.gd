extends RefCounted
## 能力の実演の台本(`CardEffectPlan`)の検証。Architecture.md 4.0.4節に対応する。
## 台本はカードから自動で組むため、カードを足したときに反則の手を指す実演が混ざらないかをここで見張る。

## 禁じる効果と、守護。指せない手は見せられず、殴られる段は守護が無くても同じ手になるため、
## 抜いても盤面の結果は変わらない(固有演出と札の字で見せる)。
const UNSEEN_EFFECTS := [
	CardEnums.EffectType.BAR_FACE_ATTACK,
	CardEnums.EffectType.LOCK_FLIP,
	CardEnums.EffectType.SEAL_FLIP,
]
const UNSEEN_KEYWORDS := [CardEnums.Keyword.GUARD]
const NO_KEYWORD := -1

var _assert: Callable


func run(assert_true: Callable) -> void:
	_assert = assert_true
	_test_every_card_plays_only_legal_moves()
	_test_every_card_has_at_least_one_step()
	_test_keyword_dict_demo_uses_the_plainest_card()
	_test_every_effect_shows_in_some_step()
	_test_every_keyword_shows_in_some_step()
	_test_every_standing_ability_shows_in_some_step()


func _test_every_card_plays_only_legal_moves() -> void:
	for card in CardLibrary.all_cards():
		for kind in CardEffectPlan.kinds(card):
			var state := _new_match()
			var actions := CardEffectPlan.stage(state, MatchState.Side.A, card, kind)
			var legal := true
			for action in actions:
				if not MatchAction.apply(state, action):
					legal = false
					break
			_assert.call(legal, "実演の台本は合法手だけを指す: %s 段%d" % [card.id, kind])
			state.free()


func _test_every_card_has_at_least_one_step() -> void:
	for card in CardLibrary.all_cards():
		_assert.call(not CardEffectPlan.kinds(card).is_empty(), "どのカードにも実演の段がある: %s" % card.id)


func _test_keyword_dict_demo_uses_the_plainest_card() -> void:
	var entry := KeywordEntries.keyword_entry(CardEnums.Keyword.GUARD)
	var demo := KeywordEntries.demo(entry)
	_assert.call(not demo.is_empty(), "守護の項目には実演がある")
	if demo.is_empty():
		return
	var card: CardData = demo["card"]
	_assert.call(card.has_keyword(CardEnums.Keyword.GUARD), "辞書の実演は、その語を持つ砂時計で見せる")
	_assert.call(int(demo["kind"]) == CardEffectPlan.Kind.GUARD, "辞書の実演は、その語の段だけを見せる")


## 効果を1つ抜いた札で同じ手を指し、画面に出る結果が変わらなければ、その効果は実演で起きていない。
func _test_every_effect_shows_in_some_step() -> void:
	for card in CardLibrary.all_cards():
		for effect in card.effects:
			if effect == null or UNSEEN_EFFECTS.has(effect.effect_type):
				continue
			var bare: CardData = card.duplicate()
			bare.effects = card.effects.filter(
				func(other: CardEffectData) -> bool: return other != effect
			)
			var called: String = CardEnums.EffectType.find_key(effect.effect_type)
			_assert.call(_shows(card, bare), "実演で効果が起きる: %s %s" % [card.id, called])


func _test_every_keyword_shows_in_some_step() -> void:
	for card in CardLibrary.all_cards():
		for keyword in card.keywords:
			if UNSEEN_KEYWORDS.has(keyword):
				continue
			var bare: CardData = card.duplicate()
			bare.keywords = card.keywords.filter(func(other: int) -> bool: return other != keyword)
			var called: String = CardEnums.Keyword.find_key(keyword)
			_assert.call(_shows(card, bare, keyword), "実演で語が働く: %s %s" % [card.id, called])


func _test_every_standing_ability_shows_in_some_step() -> void:
	var plain := CardData.new()
	for card in CardLibrary.all_cards():
		for ability: String in CardEffectPlan.PASSIVE_KINDS:
			if card.get(ability) == plain.get(ability):
				continue
			var bare: CardData = card.duplicate()
			bare.set(ability, plain.get(ability))
			_assert.call(_shows(card, bare), "実演で常在の能力が働く: %s %s" % [card.id, ability])
		if card.conditional_keyword >= 0:
			var bare: CardData = card.duplicate()
			bare.conditional_keyword = plain.conditional_keyword
			_assert.call(_shows(card, bare, card.conditional_keyword), "実演で条件付きの語が働く: %s" % card.id)


## `bare`(能力を1つ抜いた札)に差し替えると、どれかの段で画面に出るものが変わるか。
func _shows(card: CardData, bare: CardData, keyword := NO_KEYWORD) -> bool:
	return CardEffectPlan.kinds(card).any(
		func(kind: int) -> bool:
			return _watch(card, card, kind, keyword) != _watch(card, bare, kind, keyword)
	)


## `card` の台本を `played` の札で指し、手ごとに画面に出るものを並べる。
func _watch(card: CardData, played: CardData, kind: int, keyword: int) -> Array[String]:
	var state := _new_match()
	var actions := CardEffectPlan.stage(state, MatchState.Side.A, card, kind)
	for unit in state.units(MatchState.Side.A):
		if unit.data == card:
			unit.data = played
			unit.glass_intact = played.has_keyword(CardEnums.Keyword.GLASS)
	var hand: Array = state.hand[MatchState.Side.A]
	hand.assign(hand.map(func(held: CardData) -> CardData: return played if held == card else held))
	var seen: Array[String] = []
	for action in actions:
		MatchAction.apply(state, action)
		seen.append(_seen(state, keyword))
	state.free()
	return seen


## 盤面と情報帯に出るもの。抜いた語そのものの表示(`keyword`)は数えない。
func _seen(state: MatchState, keyword: int) -> String:
	var parts: Array = [state.winner if state.is_match_over() else -1]
	for side: int in [MatchState.Side.A, MatchState.Side.B]:
		for unit: CardInstance in state.board[side]:
			if unit == null:
				parts.append("-")
				continue
			var words := unit.keywords()
			words.erase(keyword)
			parts.append_array([unit.data.id, unit.health, unit.attack, unit.silenced, words])
			parts.append_array([unit.granted_effects.size(), CardSealEffects.mark_of(unit)])
			parts.append(unit.glass_intact and keyword != CardEnums.Keyword.GLASS)
		parts.append_array([state.hp[side], state.mana[side], state.max_mana[side]])
		parts.append_array([CardEarlyBellEffects.next_mana_shift(state, side)])
		for pile: Array in [state.hand[side], state.deck[side], state.graveyard[side]]:
			parts.append(pile.size())
		parts.append_array([int(state.flip_right_remaining.get(side, 0))])
		parts.append(CardPeekEffects.deck_top_seen(state, side))
		parts.append(CardPeekEffects.hand_seen(state, side))
	return str(parts)


func _new_match() -> MatchState:
	var state := MatchState.new()
	state.start_match(CardPresetDecks.basic(), CardPresetDecks.basic(), MatchState.Side.A, 1)
	return state
