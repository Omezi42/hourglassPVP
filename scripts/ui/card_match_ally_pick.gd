class_name CardMatchAllyPick
extends RefCounted
## 2段の対象選択の2段目(GameDesign.md 9章、Architecture.md 4.0.2)。相手の駒を選んだ後に、
## 移す先・戦わせる先の自分の駒(同士討ちは攻撃される相手の駒)を押して選ばせる。選んだ相手の印(`CardView.pinned`)・
## 指している駒への砂粒の弧(`CardAllyLink`)・両方の予測もここで出す。
## 選択の状態は `CardMatchSelection` が持ち、ここは段取りと表示だけを持つ。

## 1段目で選んだ駒に付ける札の字。
const FIRST_TAG := "1"

var _screen: Control
var _link: CardAllyLink
## いま指している駒の枠。指していなければ -1。
var _pointed := -1


func _init(screen: Control) -> void:
	_screen = screen
	_link = CardAllyLink.new()
	screen.add_child(_link)
	# 光の筋(`_flip_beam`)のすぐ上。ログ・結果パネルより背面。
	screen.move_child(_link, screen._flip_beam.get_index() + 1)


## 2段目を選んでいる間の札。写し詠みは撃ち直す砂術で決める。
func card() -> CardData:
	var s := _screen
	return CardCastRules.acting_card(
		s.state, s.my_side, MatchDeckTop.card_at(s.state, s.my_side, s.selection.hand_index)
	)


func candidates() -> Array[int]:
	var s := _screen
	return CardMatchEffectTarget.second_candidates(
		s.state, card(), s.my_side, s.selection.slot, s.selection.foe_slot
	)


## 2段目に選ぶ駒がいる側。
func side() -> int:
	return CardMatchEffectTarget.second_side(card(), _screen.my_side)


## 選べる駒を光らせる。
func light() -> void:
	for slot in candidates():
		_screen.view_at(side(), slot).selected = true


## 1段目で相手を選んだ後、2段目へ入る。砂術の札は構えたまま、砂時計は枠に立てたまま。
func enter(foe_side: int, foe_slot: int) -> void:
	_screen.selection.await_ally(foe_side, foe_slot)
	_screen.refresh()


## 2段目で枠を押した。選べる駒なら決め、そうでなければ1段目へ戻る。
func press(pressed_side: int, slot: int) -> void:
	if pressed_side == side() and slot in candidates():
		confirm(slot)
	else:
		back()


func confirm(second_slot: int) -> void:
	var s := _screen
	var selection: CardMatchSelection = s.selection
	var foe_side := selection.foe_side
	var foe_slot := selection.foe_slot
	if selection.slot >= 0:
		s._effect_target.confirm_second(second_slot)
		return
	s._spell.cast_at(foe_side, foe_slot, second_slot)


## 2段目から1段目へ戻る(他を押す・右クリック)。
func back() -> void:
	_screen.selection.back_to_foe()
	_screen._forecast.clear()
	_screen.refresh()


## 盤面を組み直すたび(`CardMatchTargets.refresh()`)。選んだ相手の印と、その駒だけの予測を出し直す。
func sync() -> void:
	var s := _screen
	_link.clear()
	_pointed = -1
	for view in s._foe_slots:
		view.pinned = false
	var selection: CardMatchSelection = s.selection
	if not selection.is_ally_stage():
		return
	var chosen: CardView = s.view_at(selection.foe_side, selection.foe_slot)
	chosen.pinned = true
	chosen.pin_tag = FIRST_TAG
	s._forecast.show_pair(selection, card(), -1)


## 2段目で指が枠 `at`(`CardMatchGesture.slot_at()`)の上へ来た。選べる駒なら、弧と両方の予測を出す。
func point(at: Dictionary) -> void:
	var s := _screen
	var found := -1
	if at.get("side", -1) == side() and at.slot in candidates():
		found = at.slot
	if found == _pointed:
		return
	_pointed = found
	var selection: CardMatchSelection = s.selection
	s._forecast.show_pair(selection, card(), found)
	if found < 0:
		_link.clear()
		return
	var chosen: CardView = s.view_at(selection.foe_side, selection.foe_slot)
	_link.show_link(chosen, s.view_at(side(), found))
