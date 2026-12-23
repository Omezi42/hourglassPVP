class_name CardMatchSound
extends RefCounted
## 対局中の効果音(GameDesign.md 9章)。鳴らすきっかけは2つ。
##
## - 駒の動きの節目(`CardUnitFx.beat`)。立つ・据わる・返る・崩れるなど、見えている動きに合わせる音。
## - 盤面の値(`MatchState` のシグナル)。体力の減りと手番の移り変わり。
##
## どちらも自分の操作・CPUの手・オンラインで届いた手・リプレイの再生が同じ所を通るため、
## ここ1箇所に置けば経路ごとに鳴らし忘れる余地が消える。
##
## **攻撃と効果の演出中は、体力の減る音を当たる瞬間まで預かる**(`CardMatchStrike` が砂の飛散を
## 持ち越すのと同じ理由)。解決と同時に鳴らすと、因果が逆に聞こえる。

const RISES: Array[SoundBank.Sfx] = [
	SoundBank.Sfx.RISE_LIGHT, SoundBank.Sfx.RISE_MID, SoundBank.Sfx.RISE_HEAVY
]
const LANDS: Array[SoundBank.Sfx] = [
	SoundBank.Sfx.PLACE_LIGHT, SoundBank.Sfx.PLACE, SoundBank.Sfx.PLACE_HEAVY
]
const MANAS: Array[SoundBank.Sfx] = [
	SoundBank.Sfx.MANA_1,
	SoundBank.Sfx.MANA_2,
	SoundBank.Sfx.MANA_3,
	SoundBank.Sfx.MANA_4,
	SoundBank.Sfx.MANA_5,
	SoundBank.Sfx.MANA_6,
	SoundBank.Sfx.MANA_7,
]
## 本体への一撃を大きい音にする量と、駒への効果のダメージの段の境目(中・大)。
const HEAVY_BLOW := 5
const MID_HURT := 3
const LARGE_HURT := 5
## 嵐の音を大きくする砂術のコスト。
const GRAND_SPELL_COST := 3
## 器の形を持たないカードの素材。
const PLAIN_VESSEL := "glass"

var _screen: Control
## 演出中に預かった音。当たった瞬間にまとめて鳴らす。
var _held: Array[SoundBank.Sfx] = []
## 直前のHP。`hp_changed` は新しい値しか渡さないため、減ったかどうかをここで見る。
var _hp: Dictionary = {}
var _state: MatchState
var _listening := false
## 専用の音が着地まで鳴らすため、次の立ち上がりと着地を黙らせる駒。
var _voiced: Dictionary = {}
## 攻撃が当たったフレーム。直後に来る被ダメージは、当たった音と同じ出来事なので鳴らさない。
var _strike_frame := -1


func _init(screen: Control) -> void:
	_screen = screen


## `start_match()` の**後**に張る。配り始めの初期化までは鳴らさない。
func watch(state: MatchState) -> void:
	_state = state
	_held.clear()
	_voiced.clear()
	_hp = {
		MatchState.Side.A: int(state.hp[MatchState.Side.A]),
		MatchState.Side.B: int(state.hp[MatchState.Side.B]),
	}
	state.spell_cast.connect(_on_spell_cast)
	state.hp_changed.connect(_on_hp_changed)
	state.turn_started.connect(_on_turn_started)
	_listen()


## 駒と札の動きは対局をまたいで同じ部品が受け持つため、1度だけ張る。
func _listen() -> void:
	if _listening:
		return
	_listening = true
	for view: CardView in _screen._own_slots + _screen._foe_slots:
		view.motion.beat.connect(_on_beat.bind(view))
	var strike: CardMatchEffectStrike = _screen.effect_strike
	strike.launched.connect(_on_effect_launched)
	for paper: Control in [_screen.effects.place_fx(), strike.reveal_fx()]:
		paper.connect("opened", SoundBank.play.bind(SoundBank.Sfx.CARD_REVEAL))
		paper.connect("unraveled", SoundBank.play.bind(SoundBank.Sfx.CARD_MELT))
	var own_bar: MatchInfoBand = _screen.bar_for(_screen.my_side)
	own_bar.pip_lit.connect(_on_pip_lit)


## 攻撃が当たった瞬間。`target` は狙った駒で、相手プレイヤーなら null。
func strike_hit(attacker: CardView, target: CardView) -> void:
	_strike_frame = Engine.get_process_frames()
	if _listening:
		if target != null:
			SoundBank.play(SoundBank.Sfx.CLASH)
			_ring(target)
		_ring(attacker)
	flush()


## 預かっていた音を鳴らす。効果の演出が当たった瞬間に `CardMatchEffectStrike` からも呼ぶ。
func flush() -> void:
	for sfx in _held:
		SoundBank.play(sfx)
	_held.clear()


## `view` の駒は、これから立ち上がって据わるまでの音を、登場の演出が自分で鳴らすか。
func leave_landing(view: CardView, voiced: bool) -> void:
	if voiced:
		_voiced[view] = true
	else:
		_voiced.erase(view)


func _on_beat(kind: CardUnitFx.Beat, amount: int, view: CardView) -> void:
	var far := _is_far(view)
	match kind:
		CardUnitFx.Beat.RISE:
			if not _voiced.has(view):
				SoundBank.play(RISES[amount], far)
		CardUnitFx.Beat.LAND:
			if not _voiced.erase(view):
				SoundBank.play(LANDS[amount], far)
				_ring(view)
		CardUnitFx.Beat.RUN:
			SoundBank.play(SoundBank.Sfx.RUN_QUICK if amount > 0 else SoundBank.Sfx.RUN)
		CardUnitFx.Beat.SETTLE:
			SoundBank.play(SoundBank.Sfx.SETTLE)
		CardUnitFx.Beat.HURT:
			if _strike_frame != Engine.get_process_frames():
				SoundBank.play(_hurt_sound(amount))
		CardUnitFx.Beat.CRUMBLE:
			SoundBank.play(SoundBank.Sfx.UNIT_BREAK, far)
		CardUnitFx.Beat.MELT:
			SoundBank.play(SoundBank.Sfx.POISON_MELT)
		CardUnitFx.Beat.FILM:
			SoundBank.play(SoundBank.Sfx.GLASS_BREAK)
		CardUnitFx.Beat.RECALL:
			SoundBank.play(SoundBank.Sfx.RECALL)
		CardUnitFx.Beat.FLIP:
			SoundBank.play(SoundBank.Sfx.FLIP, far)
		CardUnitFx.Beat.FLIPPED:
			_ring(view)


## 器の鳴り。素材と、いま上に残っている砂で決まる。
func _ring(view: CardView) -> void:
	if view.card == null:
		return
	var form := HourglassForms.form(view.card.art_key())
	var kind := form.rings_as if form != null else PLAIN_VESSEL
	var upper := maxf(view.stats.health, 0.0)
	var share := upper / maxf(upper + maxf(view.stats.attack, 0.0), 1.0)
	SoundBank.play_vessel(kind, share, _is_far(view))


func _is_far(view: CardView) -> bool:
	return _screen._foe_slots.has(view)


static func _hurt_sound(amount: int) -> SoundBank.Sfx:
	if amount >= LARGE_HURT:
		return SoundBank.Sfx.HURT_LARGE
	return SoundBank.Sfx.HURT_MID if amount >= MID_HURT else SoundBank.Sfx.HURT_SMALL


## 効果の砂が動き出した。砂術は、刻まれて嵐になるまでを1つの音で鳴らす。尺を詰めた演出では、
## 嵐の山が着弾に遅れるため砂が飛ぶ音にする。
func _on_effect_launched(card: CardData, quick: bool) -> void:
	if not card.is_spell or quick or ShortFx.is_on():
		SoundBank.play(SoundBank.Sfx.THROW)
	elif card.cost >= GRAND_SPELL_COST:
		SoundBank.play(SoundBank.Sfx.SPELL)
	else:
		SoundBank.play(SoundBank.Sfx.SPELL_LIGHT)


func _on_pip_lit(value: int) -> void:
	SoundBank.play(MANAS[clampi(value, 1, MANAS.size()) - 1])


## 手元から撃った砂術の札がほどける。中央で開いて見せる札は `unraveled` の側で鳴る。
func _on_spell_cast(side: int, _card: CardData) -> void:
	if side == _screen.my_side and _screen.is_interactive():
		SoundBank.play(SoundBank.Sfx.CARD_MELT)


func _on_hp_changed(side: int, new_hp: int) -> void:
	var lost := int(_hp.get(side, new_hp)) - new_hp
	_hp[side] = new_hp
	if lost <= 0:
		return
	var sfx := SoundBank.Sfx.DAMAGE_HEAVY if lost >= HEAVY_BLOW else SoundBank.Sfx.DAMAGE
	if not _screen.strike_busy():
		SoundBank.play(sfx)
	elif not _held.has(sfx):
		_held.append(sfx)


## 手番が移った。**前の手番が終わった音**なので、対局の最初の手番と、自分の番の鉢が鳴る手番では鳴らさない。
func _on_turn_started(side: int) -> void:
	if _state.turn_count > 1 and not _screen.hears_own_turn(side):
		SoundBank.play(SoundBank.Sfx.TURN_END)


## 結果の画面へ移る瞬間に、**BGMを止めて短いジングルへ切り替える**(GameDesign.md 9章)。
## `CardMatchFinale` から呼ぶ(操作する対局だけ。再生は曲も止めない)。
func play_result() -> void:
	MusicPlayer.stop()
	var won: bool = _state.winner == _screen.my_side
	SoundBank.play(SoundBank.Sfx.RESULT_WIN if won else SoundBank.Sfx.RESULT_LOSE)
