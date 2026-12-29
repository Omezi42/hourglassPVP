class_name CardMatchEffectTarget
extends RefCounted
## 砂時計を場へ出すときの設置効果の対象選択(GameDesign.md 9章)。
##
## `card_match_screen.gd` が1000行の上限に達しているため切り出した。
## `CardMatchSpell` と同じく、対局画面の状態を読んで `MatchAction.play()` を
## 投げるだけで、自分では何も持たない。

## 相手の駒の次に自分の駒も選ぶ効果(移す先を取る汲砂の刻の効果と戦わせる効果)。
const ALLY_PICK_TYPES := [
	CardEnums.EffectType.DRAIN_ATTACK_TO_ALLY,
	CardEnums.EffectType.TRANSFER_TOTAL_FROM_FOE,
	CardEnums.EffectType.SWAP_TOTAL_WITH_ALLY,
	CardEnums.EffectType.FIGHT_FOE,
	CardEnums.EffectType.FIGHT_FOE_TO_DEATH,
]

var _screen: Control


func _init(screen: Control) -> void:
	_screen = screen


## その砂時計の設置効果が対象を1体選ぶなら、どちら側から選ぶか。取らないなら -1。
func target_side(card: CardData) -> int:
	return side_for(card, _screen.my_side)


## 手札の1枚(砂時計・砂術とも)が対象を1体選ぶなら、どちら側から選ぶか。取らないなら -1。
static func side_for(card: CardData, my_side: int) -> int:
	var effect := targeting_effect(card)
	if effect == null:
		return -1
	if (
		effect.target
		in [CardEnums.EffectTarget.ENEMY_UNIT, CardEnums.EffectTarget.ENEMY_UNIT_OR_PLAYER]
	):
		return MatchState.other_side(my_side)
	return my_side


## 手札の1枚が出したときに対象を1体選ぶ効果。取らないなら null。
static func targeting_effect(card: CardData) -> CardEffectData:
	for effect in card.effects_for(CardEnums.Trigger.ON_PLAY):
		if effect.picks_target():
			return effect
	return null


## その駒を対象に選べるか。条件付きの対象(総量5・攻撃力>体力)は満たす駒だけを
## 選ばせる(GameDesign.md 6章)。判定は解決側と同じ `eligible_target()` を使う。
static func can_target(state: MatchState, card: CardData, side: int, slot: int) -> bool:
	var unit: CardInstance = state.board[side][slot]
	if picks_foe_pair(card) and not CardTurncoatEffects.can_be_sent(unit):
		return false
	return unit != null and CardEffectResolver.eligible_target(unit, targeting_effect(card))


## 相手プレイヤー(HPの器)も対象に選べるか(追砂の刻。GameDesign.md 9章)。
static func can_target_face(card: CardData) -> bool:
	var effect := targeting_effect(card)
	return effect != null and effect.target == CardEnums.EffectTarget.ENEMY_UNIT_OR_PLAYER


## 1体を選んだ後に、もう1体も選ばせる札か(2段の対象選択。GameDesign.md 9章)。
static func needs_second_pick(card: CardData) -> bool:
	var effect := targeting_effect(card)
	return effect != null and (ALLY_PICK_TYPES.has(effect.effect_type) or picks_foe_pair(card))


## 2段とも相手の駒を選ぶ札か(同士討ち)。1段目が攻撃する駒、2段目が攻撃される駒。
static func picks_foe_pair(card: CardData) -> bool:
	var effect := targeting_effect(card)
	return effect != null and effect.effect_type == CardEnums.EffectType.FORCE_FOE_ATTACK


## 2段目に選ぶ駒がいる側。
static func second_side(card: CardData, my_side: int) -> int:
	return MatchState.other_side(my_side) if picks_foe_pair(card) else my_side


## 2段目で選べる駒の枠。生きている駒だけで、設置する枠(砂術は -1)と、同士討ちで1段目に選んだ駒は含めない。
static func second_candidates(
	state: MatchState, card: CardData, my_side: int, placing_slot: int, first_slot: int
) -> Array[int]:
	var found: Array[int] = []
	if not needs_second_pick(card):
		return found
	var side := second_side(card, my_side)
	var taken := placing_slot if side == my_side else first_slot
	for slot in MatchState.BOARD_SIZE:
		var unit: CardInstance = state.board[side][slot]
		if unit != null and not unit.is_dead() and slot != taken:
			found.append(slot)
	return found


## 選んだ駒から、手に載せる対象の指定を組む。2体目が無ければ `second_slot` は -1。
static func pair_target(card: CardData, side: int, slot: int, second_slot: int) -> Dictionary:
	if second_slot < 0:
		return {"side": side, "slot": slot}
	if picks_foe_pair(card):
		return {"side": side, "slot": second_slot, CardTurncoatEffects.ATTACKER_KEY: slot}
	return {"side": side, "slot": slot, CardDuelEffects.OWN_SLOT_KEY: second_slot}


## 対象に選べる駒が1体でもいるか。いなければ対象選択へ入らずそのまま出す(効果は不発)。
## 本体も選べる効果は、駒がいなくても本体を選ばせる。
static func has_candidate(state: MatchState, card: CardData, side: int) -> bool:
	if can_target_face(card):
		return true
	# HPの条件(エンバー)を満たさないと効果は不発のため、対象を選ばせずにそのまま出す。
	var effect := targeting_effect(card)
	if effect != null:
		var mine := (
			side
			if effect.target == CardEnums.EffectTarget.ALLY_UNIT
			else MatchState.other_side(side)
		)
		if not CardBackWaterEffects.hp_condition_met(state, mine, effect):
			return false
	for slot in MatchState.BOARD_SIZE:
		if can_target(state, card, side, slot):
			return true
	return false


## 出す(撃つ)前に対象を1体選ばせるか。写し詠みは `card` に撃ち直す砂術を渡す。
static func aims(state: MatchState, my_side: int, card: CardData) -> bool:
	return side_for(card, my_side) >= 0 and has_candidate(state, card, side_for(card, my_side))


## 手札の1枚を出す。対象を取り、かつ選べる相手がいるときだけ対象選択へ入る。
func begin(index: int, slot: int) -> void:
	var card: CardData = MatchDeckTop.card_at(_screen.state, _screen.my_side, index)
	if choose_from_grave(
		_screen,
		card,
		func(target: Dictionary) -> void:
			_screen._perform(MatchAction.play(_screen.my_side, index, slot, target))
	):
		return
	var side := target_side(card)
	if side >= 0 and has_candidate(_screen.state, card, side):
		_screen.selection.await_target(index, slot)
		_screen.refresh()
		return
	# `_perform()` が `_finish_action()` の中で `refresh()` まで済ませる
	# (単体を狙う設置効果は紋章が届くまで遅らせる。`CardMatchEffectStrike`)ため、
	# ここで重ねて呼ぶと、その演出より先に盤面を再同期してしまう。
	# 選択は `_perform()` より先に解除する。残したままだと、その `refresh()` で
	# 詰めて同じ位置へ来た次の手札が選択状態で描かれる。
	_screen.selection.clear()
	_screen._perform(MatchAction.play(_screen.my_side, index, slot))


## 対象選択中の砂時計を、選ばれた1体を対象にして出す。もう1体も選ぶ札は2段目へ進む
## (候補が1体ならそれを載せて出し、0体なら載せない)。
func confirm(side: int, slot: int) -> void:
	var selection: CardMatchSelection = _screen.selection
	var card: CardData = MatchDeckTop.card_at(_screen.state, _screen.my_side, selection.hand_index)
	var others := second_candidates(_screen.state, card, _screen.my_side, selection.slot, slot)
	if others.size() >= 2:
		selection.await_ally(side, slot)
		_screen.refresh()
		return
	_play_with(pair_target(card, side, slot, others[0] if others.size() == 1 else -1))


## 2段目で選ばれた駒を載せて出す。
func confirm_second(second_slot: int) -> void:
	var selection: CardMatchSelection = _screen.selection
	var card: CardData = MatchDeckTop.card_at(_screen.state, _screen.my_side, selection.hand_index)
	_play_with(pair_target(card, selection.foe_side, selection.foe_slot, second_slot))


func _play_with(target: Dictionary) -> void:
	var selection: CardMatchSelection = _screen.selection
	var hand_index := selection.hand_index
	var play_slot := selection.slot
	# **`_perform()` より先に選択を解除する。**`_perform()` は演出を挟まない手なら
	# 同じ呼び出しの中で `refresh()` まで進み、`CardMatchTargets.refresh()` が
	# `selection.is_targeting()` を見て手札を読み直す。選択を残したまま呼ぶと、
	# 既に場へ出て手札から消えたカードを `hand_index` で読みに行き、
	# 「Out of bounds get index」で落ちる(実際に踏んだ)。
	_screen.selection.clear()
	# **ここでも `_screen.refresh()` を重ねて呼ばない**(`begin()` のコメントと同じ理由)。
	# ハンマーのように単体へダメージを与える設置効果は、紋章が対象へ飛んで実際に
	# 当てる演出(`CardMatchEffectStrike`)を組んでおり、`_finish_action()` が
	# その演出が終わるまで `refresh()` を遅らせる。ここで呼び直すと、演出の途中で
	# 既にダメージ・破壊済みの盤面を見せてしまう。
	_screen._perform(MatchAction.play(_screen.my_side, hand_index, play_slot, target))
	_screen._reader.hide_now()


## 墓地から1体を選ぶ効果(GameDesign.md 6章・9章)なら、墓地の一覧を開いて選ばせ、
## 選んだら `perform` へ `{"grave_index": i}` を渡す。選べるものが無ければ選ばずに出す
## (効果は不発)。選ぶ一覧を開いたら true。
static func choose_from_grave(screen: Control, card: CardData, perform: Callable) -> bool:
	if CardForesightEffects.peek_choice_effect(card) != null:
		return choose_from_peek(screen, card, perform)
	if CardPeekEffects.choice_effect(card) != null:
		return choose_from_foe(screen, card, perform)
	var effect := CardCastRules.grave_choice_effect(card)
	if effect == null:
		return false
	var spells := CardCastRules.picks_spell(effect)
	var choices := CardCastRules.grave_choices(screen.state, screen.my_side, spells)
	if choices.is_empty():
		return false
	screen._pile.open_choice(
		card.display_name,
		"墓地から%sを選んでください" % ("砂術を1枚" if spells else "砂時計を1体"),
		screen.state.graveyard[screen.my_side],
		choices,
		func(grave_index: int) -> void:
			screen.selection.clear()
			perform.call({"grave_index": grave_index})
			screen._reader.hide_now(),
		func() -> void:
			screen.selection.clear()
			screen.refresh()
	)
	return true


## 山札の上を見て選ぶ効果(スコープ・予兆。GameDesign.md 6章・9章)なら、見た札だけを墓地の一覧と同じ部品で並べて選ばせ、
## 選んだら `perform` へ `{"peek_index": i}`(見た札の位置)を渡す。スコープは「そのままにする」で選ばずに進む(選びの指定なし)。
## 山札が空なら選ばずに出す(効果は不発)。選ぶ一覧を開いたら true。
static func choose_from_peek(screen: Control, card: CardData, perform: Callable) -> bool:
	var effect := CardForesightEffects.peek_choice_effect(card)
	var seen := CardForesightEffects.peeked(screen.state, screen.my_side, effect)
	if seen.is_empty():
		return false
	var indices: Array[int] = []
	for i in seen.size():
		indices.append(i)
	var optional := effect.effect_type == CardEnums.EffectType.PEEK_KEEP_OR_MILL
	var note := "墓地へ置くなら、そのカードを選んでください" if optional else "手札に加える1枚を選んでください"
	var done := func() -> void:
		screen.selection.clear()
		screen._reader.hide_now()
	screen._pile.open_choice(
		card.display_name,
		note,
		screen.state.deck[screen.my_side],
		indices,
		func(peek_index: int) -> void:
			done.call()
			perform.call({CardForesightEffects.PEEK_KEY: peek_index}),
		func() -> void:
			if optional:
				done.call()
				perform.call({})
				return
			screen.selection.clear()
			screen.refresh(),
		"そのままにする",
		not optional
	)
	return true


## 相手のカードを見て選ぶ効果(スパイ・ファントム。GameDesign.md 6章・9章)なら、見た札だけを墓地の一覧と同じ部品で並べて選ばせ、
## 選んだら `perform` へ `{"peek_index": i}`(見た札の位置)を渡す。スパイは「そのままにする」で選ばずに進み(選びの指定なし)、
## ファントムは取りやめる道が無い。見る札が無ければ選ばずに出す(効果は不発)。選ぶ一覧を開いたら true。
static func choose_from_foe(screen: Control, card: CardData, perform: Callable) -> bool:
	var effect := CardPeekEffects.choice_effect(card)
	var foe_side := MatchState.other_side(screen.my_side)
	var seen := CardPeekEffects.seen_cards(screen.state, screen.my_side, effect)
	if seen.is_empty():
		return false
	var optional := effect.effect_type == CardEnums.EffectType.PEEK_FOE_TOP_KEEP_OR_MILL
	var pile: Array = screen.state.deck[foe_side] if optional else screen.state.hand[foe_side]
	var indices: Array[int] = []
	for i in seen.size():
		indices.append(i)
	var note := "相手の山札の一番上です。墓地へ置くなら、このカードを選んでください" if optional else "相手の手札から、写す1枚を選んでください"
	var done := func() -> void:
		screen.selection.clear()
		screen._reader.hide_now()
	screen._pile.open_choice(
		card.display_name,
		note,
		pile,
		indices,
		func(peek_index: int) -> void:
			done.call()
			perform.call({CardPeekEffects.PEEK_KEY: peek_index}),
		func() -> void:
			if optional:
				done.call()
				perform.call({})
				return
			screen.selection.clear()
			screen.refresh(),
		"そのままにする",
		not optional
	)
	return true
