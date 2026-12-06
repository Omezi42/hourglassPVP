class_name CardCpuEffectValue
extends RefCounted
## CPUが設置効果1件の値打ちを見積もる(`CardCpuStrategy._card_value()` から。Architecture.md 8.1節)。
## 効果の種類ごとの見積もりと、テーマごとの固有効果(`Card*Effects.cpu_value()`)への振り分けを持つ。
## 対象の選び方(いちばん強い相手など)は `CardCpuStrategy` のものを使う。

## 出さないための十分大きな減点。自分のHPを払うと負ける手へ付ける。
const SELF_KILL_PENALTY := 100.0
## 墓地から1体を手札へ戻す価値。ドロー1枚(3.0)と同じに見る。
const RECOVER_VALUE := 3.0
## 相手が出した駒の砂を落とす1粒の値打ち(ウォッチマン)。相手の駒の寿命を縮める。
const FOE_ENTER_DROP_VALUE := 0.8

var _cpu: CardCpuStrategy


func _init(cpu: CardCpuStrategy) -> void:
	_cpu = cpu


## テーマごとの固有効果(`Card*Effects`)の見積もり。どれにも当たらなければ null。
func _themed_value(state: MatchState, side: int, effect: CardEffectData) -> Variant:
	# 定数にせず関数の中で並べる(const から互いのクラスを読むと読み込みが循環する。Pitfalls.md)。
	var themes: Array[GDScript] = [
		CardLegendEffects,
		CardBackWaterEffects,
		CardBlazeSandEffects,
		CardEarlyBellEffects,
		CardFuseSandEffects,
		CardForesightEffects,
		CardPourSandEffects,
		CardThirdEffects,
	]
	for theme in themes:
		if theme.handles(effect.effect_type):
			return theme.cpu_value(state, side, effect)
	return null


func on_play_value(state: MatchState, side: int, effect: CardEffectData) -> float:
	var foe_side := MatchState.other_side(side)
	var value := 0.0
	# 置く前の盤面で数える(この駒自身は数に入らない)。条件を満たさない効果は見積もらない。
	if (
		(
			effect.condition_scope == CardEnums.ConditionScope.ENEMY_OUTNUMBERS
			and state.units(foe_side).size() <= state.units(side).size()
		)
		or (
			effect.condition_scope == CardEnums.ConditionScope.ENEMY_COUNT_AT_LEAST
			and state.units(foe_side).size() < effect.condition_total
		)
		or not CardBackWaterEffects.hp_condition_met(state, side, effect)
		or not CardEarlyBellEffects.mana_condition_met(state, side, effect)
		or not CardForesightEffects.grave_condition_met(state, side, effect)
		or not CardTurncoatEffects.leads_met(state, side, effect, false)
	):
		return value
	var themed: Variant = _themed_value(state, side, effect)
	if themed != null:
		return float(themed)
	match effect.effect_type:
		CardEnums.EffectType.DAMAGE_PLAYER:
			value = effect.value * CardCpuStrategy.FACE_WEIGHT
			if effect.target == CardEnums.EffectTarget.OWN_PLAYER:
				# HPを払う効果(烈砂の刻)。払えば負けるときは出さない。
				value = -value if state.hp[side] > effect.value else -SELF_KILL_PENALTY
		CardEnums.EffectType.DAMAGE_PLAYER_PER_ENEMY_UNIT:
			value = state.units(foe_side).size() * effect.value * CardCpuStrategy.FACE_WEIGHT
		CardEnums.EffectType.DAMAGE_PLAYER_PER_GRAVE_SPELL:
			value = (
				CardCastRules.grave_spell_count(state, side)
				* effect.value
				* CardCpuStrategy.FACE_WEIGHT
			)
		CardEnums.EffectType.DAMAGE_PLAYER_PLUS_FLIPS:
			value = CardCastRules.flip_damage(state, side, effect) * CardCpuStrategy.FACE_WEIGHT
		CardEnums.EffectType.DRAW:
			value = effect.value * 3.0
		CardEnums.EffectType.TUTOR_SPELL:
			if state.deck[side].any(func(card: CardData) -> bool: return card.is_spell):
				value = effect.value * 3.0
		CardEnums.EffectType.DESTROY_UNIT:
			if effect.target == CardEnums.EffectTarget.ALLY_UNIT:
				# 自分の駒を払う(砂葬)。払う駒の生涯ダメージぶんを失う。
				var paid := _cpu.sacrifice_slot(state, side)
				if paid >= 0:
					value = -float(state.board[side][paid].lifetime_damage())
			elif effect.target == CardEnums.EffectTarget.ALL_ENEMY_UNITS:
				# 全体除去(ヴィジョン)。並んでいる駒の生涯ダメージがそのまま積み上がる。
				for unit in state.units(foe_side):
					if CardEffectResolver.eligible_target(unit, effect):
						value += float(unit.lifetime_damage())
			else:
				var target := _cpu.strongest_enemy(state, foe_side, effect)
				if target >= 0:
					value = float(state.board[foe_side][target].lifetime_damage())
		CardEnums.EffectType.DAMAGE_UNIT:
			# **対象の広さを見る。**全体(ALL_ENEMY_UNITS)は並んでいるぶんだけ積み上がるが、
			# 単体(ENEMY_UNIT)は1体ぶんしかない。区別しないと単体除去を過大評価する。
			if effect.target == CardEnums.EffectTarget.ENEMY_UNIT and effect.random_target:
				# どの駒に当たるか選べないため、相手の駒の平均を見る。
				var foes := state.units(foe_side)
				for foe in foes:
					value += _cpu.damage_value(foe, effect.value) / foes.size()
			elif effect.target == CardEnums.EffectTarget.ENEMY_UNIT:
				var slot := _cpu.strongest_enemy(state, foe_side)
				if effect.lowest_health_target:
					slot = CardEffectResolver.lowest_health_slot(state, foe_side, effect)
				if slot >= 0:
					value = _cpu.damage_value(state.board[foe_side][slot], effect.value)
			elif effect.target == CardEnums.EffectTarget.ENEMY_UNIT_OR_PLAYER:
				value = _cpu.unit_or_face_pick(state, foe_side, effect.value)["value"]
			else:
				for unit in state.units(foe_side):
					value += _cpu.damage_value(unit, effect.value)
		CardEnums.EffectType.SWAP_STATS:
			# **味方を反転させる効果は、相手を反転させるのと価値の向きが逆**。
			# 攻撃力が体力を上回った駒を戻すと寿命が伸びる(GameDesign.md 1章)。
			if effect.target == CardEnums.EffectTarget.ALLY_UNIT:
				value = float(CardCpuAllyValue.best_flip(state, side)["gain"])
			elif effect.target == CardEnums.EffectTarget.ALL_ALLY_UNITS:
				# 自分の盤面をまとめて反転するのは**得とは限らない**。損になる駒も
				# あるため、増減をそのまま足し合わせる(負の値になりうる)。
				# 絞り込み(大合唱)を満たす駒だけが返る。反転トリガーを持つ駒はその価値も積む。
				for unit in state.units(side):
					if not CardEffectResolver.eligible_target(unit, effect):
						continue
					value += (
						CardCpuStrategy.lifetime_of(unit.attack, unit.health)
						- float(unit.lifetime_damage())
					)
					if unit.data.effects_for(CardEnums.Trigger.ON_FLIP).size() > 0:
						value += CardCpuStrategy.FLIP_TRIGGER_BONUS
			elif effect.target == CardEnums.EffectTarget.ALL_ENEMY_UNITS:
				for unit in state.units(foe_side):
					value += CardCpuStrategy.swap_value(unit)
			elif effect.target == CardEnums.EffectTarget.ALL_OTHER_UNITS:
				# 敵味方まとめて返す(アイオーン)。味方は寿命の増減、相手は返す価値をそのまま足す。
				for unit in state.units(side):
					if unit.flippable():
						value += (
							CardCpuStrategy.lifetime_of(unit.attack, unit.health)
							- float(unit.lifetime_damage())
						)
				for unit in state.units(foe_side):
					if unit.flippable():
						value += CardCpuStrategy.swap_value(unit)
			else:
				var slot := _cpu.strongest_enemy(state, foe_side)
				if slot >= 0:
					value = CardCpuStrategy.swap_value(state.board[foe_side][slot])
		CardEnums.EffectType.RETURN_TO_HAND:
			# 相手の駒を1体、盤面から丸ごと消す。破壊と違い撃ち直されるため、
			# 生涯ダメージそのままではなく控えめに見る。
			var slot := _cpu.strongest_enemy(state, foe_side)
			if slot >= 0:
				value = float(state.board[foe_side][slot].lifetime_damage()) * 0.7
		CardEnums.EffectType.HEAL_PLAYER:
			value = effect.value * CardCpuStrategy.FACE_WEIGHT
		CardEnums.EffectType.HEAL_PLAYER_PER_ENEMY_UNIT:
			value = state.units(foe_side).size() * effect.value * CardCpuStrategy.FACE_WEIGHT
		CardEnums.EffectType.ADD_TOTAL:
			value = effect.value * 2.0
		CardEnums.EffectType.DROP_SAND:
			# 相手全体の砂を落とすのは諸刃(体力が減るが攻撃力が上がる)。
			# 寿命を縮めるぶんだけを見る。
			if effect.target == CardEnums.EffectTarget.ALL_ENEMY_UNITS:
				value = state.units(foe_side).size() * effect.value * 0.8
			elif effect.target == CardEnums.EffectTarget.ENTERING_FOE_UNIT:
				value = effect.value * FOE_ENTER_DROP_VALUE
			elif effect.target == CardEnums.EffectTarget.ALLY_UNIT:
				# 味方の砂を落とすのは「体力を攻撃力へ換える」取引であり、
				# 得な駒とそうでない駒がある。いちばん得をする駒の増分を見る。
				value = float(CardCpuAllyValue.best_drop(state, side, effect.value)["gain"])
		CardEnums.EffectType.RAISE_SAND:
			# 砂を上へ戻す(GameDesign.md 6章)。味方なら寿命が伸びるぶんの増分、
			# 相手なら抜ける攻撃力ぶん(こちらの本体・駒がその手番に受けずに済む量)を見る。
			if effect.target == CardEnums.EffectTarget.ALLY_UNIT:
				value = float(CardCpuAllyValue.best_raise(state, side, effect.value)["gain"])
			elif effect.target == CardEnums.EffectTarget.ALL_ENEMY_UNITS:
				for unit in state.units(foe_side):
					value += float(mini(unit.attack, effect.value)) * CardCpuStrategy.FACE_WEIGHT
			elif effect.target == CardEnums.EffectTarget.ENEMY_UNIT:
				var slot := _cpu.strongest_enemy(state, foe_side)
				if slot >= 0:
					var foe: CardInstance = state.board[foe_side][slot]
					value = float(mini(foe.attack, effect.value)) * CardCpuStrategy.FACE_WEIGHT
			elif effect.target == CardEnums.EffectTarget.DAMAGING_FOE:
				# 殴ってきた駒の攻撃力を抜く(パリィ)。誰が殴るかは見えないため、抜ける量の見込みだけを見る。
				value = float(effect.value) * CardCpuStrategy.FACE_WEIGHT
		CardEnums.EffectType.INVERT_PLAYER_HP:
			# 残りHPと失ったHPを入れ替える。**劣勢のときだけ得になる**(満タンで撃つと負ける)。
			var own: int = state.hp[side]
			value = float(MatchState.INITIAL_HP - own * 2) * CardCpuStrategy.FACE_WEIGHT
		CardEnums.EffectType.ADD_ATTACK:
			value = effect.value * 2.0
		CardEnums.EffectType.SUMMON:
			var token := CardLibrary.find_by_id(effect.card_id)
			if token != null and state.units(side).size() < MatchState.BOARD_SIZE:
				value = CardCpuStrategy.lifetime_damage(token)
		CardEnums.EffectType.GRANT_KEYWORD:
			value = 2.0
			if effect.keyword == CardEnums.Keyword.QUICK:
				value = CardBlazeSandEffects.quick_grant_value(state, side, effect)
			elif effect.keyword == CardEnums.Keyword.STILL:
				value = CardSealEffects.still_value(state, side, effect)
		CardEnums.EffectType.ADD_TOTAL_PER_GRAVE:
			value = CardCastRules.grave_unit_count(state, side) * effect.value * 2.0
		CardEnums.EffectType.RECOVER_FROM_GRAVE, CardEnums.EffectType.RECOVER_SPELL_FROM_GRAVE:
			var spells := CardCastRules.picks_spell(effect)
			if not CardCastRules.grave_choices(state, side, spells).is_empty():
				value = RECOVER_VALUE
		CardEnums.EffectType.REVIVE_FROM_GRAVE:
			var pick := CardCastRules.best_grave_choice(state, side)
			if pick >= 0:
				var revived: CardData = state.graveyard[side][pick]
				value = CardCpuStrategy.lifetime_damage(revived)
		CardEnums.EffectType.RESET_FLIP:
			# 戻した駒がもう一度起こせる反転トリガーの数だけを見る。
			for unit in state.units(side):
				if (
					unit.flipped_this_turn
					and unit.data.effects_for(CardEnums.Trigger.ON_FLIP).size() > 0
				):
					value += CardCpuStrategy.FLIP_TRIGGER_BONUS
		CardEnums.EffectType.GAIN_FLIP_RIGHT:
			# 反転権1回は総量+1とほぼ同じ値打ち(GameDesign.md 6章)。ADD_TOTAL と同じに見る。
			value = effect.value * 2.0
		CardEnums.EffectType.SILENCE:
			var slot := _cpu.strongest_enemy(state, foe_side)
			if slot >= 0 and not state.board[foe_side][slot].keywords().is_empty():
				value = 3.0
	return value
