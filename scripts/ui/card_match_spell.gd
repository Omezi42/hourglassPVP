class_name CardMatchSpell
extends RefCounted
## 砂術を撃つ操作の段取り(GameDesign.md 6章)。
##
## `card_match_screen.gd` が1000行の上限に達しているため切り出した。
## 対局画面の状態を読んで `MatchAction.cast()` を投げるだけで、自分では何も持たない。

var _screen: Control


func _init(screen: Control) -> void:
	_screen = screen


## 対象を1体選ばない砂術を、手札より上へ運んで離したとき(GameDesign.md 9章「砂術」)。
## 墓地から選ぶものはここで一覧を開く。対象を取るのに選べる対象がいないものは、対象なしで撃つ(不発)。
func release(index: int) -> void:
	var card: CardData = MatchDeckTop.card_at(_screen.state, _screen.my_side, index)
	if CardMatchEffectTarget.choose_from_grave(
		_screen,
		CardCastRules.acting_card(_screen.state, _screen.my_side, card),
		func(target: Dictionary) -> void: _cast(index, target)
	):
		return
	# `_perform()` が `_finish_action()` の中で `refresh()` まで済ませるため、
	# ここで重ねて呼ばない(`CardMatchEffectTarget.begin()` と同じ理由)。
	_cast(index)
	_screen._reader.hide_now()


## 1体目を選んだ。もう1体も選ぶ札で候補が2体以上なら2段目へ進み、1体ならそれを載せて撃ち、0体なら載せずに撃つ。
func choose(side: int, slot: int) -> void:
	var s := _screen
	var others := CardMatchEffectTarget.second_candidates(
		s.state, _acting_card(), s.my_side, -1, slot
	)
	if others.size() >= 2:
		s._targets.ally.enter(side, slot)
		return
	cast_at(side, slot, others[0] if others.size() == 1 else -1)


## 選んでいる砂術。写し詠みは撃ち直す砂術で決める。
func _acting_card() -> CardData:
	var s := _screen
	return CardCastRules.acting_card(
		s.state, s.my_side, MatchDeckTop.card_at(s.state, s.my_side, s.selection.hand_index)
	)


## 対象選択中の砂術を、選ばれた1体へ撃つ。`second_slot` は2段の対象選択で選んだ2体目(無ければ -1)。
func cast_at(side: int, slot: int, second_slot := -1) -> void:
	var index: int = _screen.selection.hand_index
	# **`_perform()` より先に選択を解除する**(`CardMatchEffectTarget.confirm()` と同じ理由。
	# 選択を残したまま呼ぶと、`refresh()` が既に手札から消えたカードを読みに行って落ちる)。
	# **ここでも `_screen.refresh()` を重ねて呼ばない**。単体へダメージを与える砂術
	# (砕砂等)は紋章が対象へ飛ぶ演出(`CardMatchEffectStrike`)を組んでおり、
	# `_finish_action()` がその演出が終わるまで `refresh()` を遅らせる。
	_cast(index, CardMatchEffectTarget.pair_target(_acting_card(), side, slot, second_slot))


## 撃つ。紋章はその札から飛び立つ。
func _cast(index: int, target := {}) -> void:
	_screen._effect_strike.note_spell_origin(_screen.my_side, _screen._hand.center_of(index))
	_screen.selection.clear()
	_screen._perform(MatchAction.cast(_screen.my_side, index, target))
	_screen._reader.hide_now()


## その砂術が対象を1体選ぶなら、どちら側から選ぶか。取らないなら -1。
func target_side(card: CardData) -> int:
	return CardMatchEffectTarget.side_for(card, _screen.my_side)
