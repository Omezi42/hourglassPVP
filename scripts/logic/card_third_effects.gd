class_name CardThirdEffects
extends RefCounted
## 第3弾のテーマごとの固有効果(汲砂・寝返り・写し身・封じ・決闘・盗み見の刻とテーマ外のレジェンド。プレゼントのシープも含む。GameDesign.md 6章)を
## 束ねて振り分ける。`CardEffectResolver` が1000行の上限に近いため、第3弾の解決の入口をここへ分けている。
## 各テーマは自分の `handles()` / `apply()` / `cpu_value()` を持ち、ここは当たるテーマへ渡すだけ。

var _draw_sand: CardDrawSandEffects
var _turncoat: CardTurncoatEffects
var _mirror: CardMirrorEffects
var _seal: CardSealEffects
var _duel: CardDuelEffects
var _peek: CardPeekEffects
var _exchange: CardExchangeEffects
var _flock: CardFlockEffects


func _init(state: MatchState, resolver: CardEffectResolver) -> void:
	_draw_sand = CardDrawSandEffects.new(state, resolver)
	_turncoat = CardTurncoatEffects.new(state, resolver)
	_mirror = CardMirrorEffects.new(state, resolver)
	_seal = CardSealEffects.new(state, resolver)
	_duel = CardDuelEffects.new(state, resolver)
	_peek = CardPeekEffects.new(state, resolver)
	_exchange = CardExchangeEffects.new(state, resolver)
	_flock = CardFlockEffects.new(state, resolver)


## 第3弾のテーマ(クラス)の並び。定数にせず関数の中で並べる(const から互いのクラスを読むと読み込みが循環する。Pitfalls.md)。
static func _themes() -> Array[GDScript]:
	return [
		CardDrawSandEffects,
		CardTurncoatEffects,
		CardMirrorEffects,
		CardSealEffects,
		CardDuelEffects,
		CardPeekEffects,
		CardExchangeEffects,
		CardFlockEffects,
	]


static func handles(effect_type: int) -> bool:
	for theme in _themes():
		if theme.handles(effect_type):
			return true
	return false


func apply(
	side: int,
	unit: CardInstance,
	effect: CardEffectData,
	hint: Dictionary,
	from_slot: int,
	origin: int
) -> void:
	var instances := [_draw_sand, _turncoat, _mirror, _seal, _duel, _peek, _exchange, _flock]
	var themes := _themes()
	for i in themes.size():
		if themes[i].handles(effect.effect_type):
			instances[i].apply(side, unit, effect, hint, from_slot, origin)
			return


## CPUの見積もり。どのテーマにも当たらなければ null。
static func cpu_value(state: MatchState, side: int, effect: CardEffectData) -> Variant:
	for theme in _themes():
		if theme.handles(effect.effect_type):
			return theme.cpu_value(state, side, effect)
	return null
