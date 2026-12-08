class_name CardMatchAllyPick
extends RefCounted
## 2段の対象選択の2段目(GameDesign.md 9章、Architecture.md 4.0.2)。相手の駒を選んだ後に、
## 移す先・戦わせる先の自分の駒を押して選ばせる。選んだ相手の印(`CardView.pinned`)・
## 指している自分の駒への砂粒の弧(`CardAllyLink`)・両方の予測もここで出す。
## 選択の状態は `CardMatchSelection` が持ち、ここは段取りと表示だけを持つ。

var _screen: Control
var _link: CardAllyLink
var _forecast_views: Array[CardView] = []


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
	return CardMatchEffectTarget.ally_candidates(s.state, card(), s.my_side, s.selection.slot)


## 1段目で相手を選んだ後、2段目へ入る。砂術は札を卓の左に構えたまま(矢印は引かない)。
func enter(foe_side: int, foe_slot: int) -> void:
	var s := _screen
	var selection: CardMatchSelection = s.selection
	selection.await_ally(foe_side, foe_slot)
	if selection.slot < 0:
		if not s._spell_aim.is_showing():
			var hand_card := MatchDeckTop.card_at(s.state, s.my_side, selection.hand_index)
			s._spell_aim.show_card(hand_card, s.get_local_mouse_position(), s.layout)
		s._spell_aim.hold_card()
	s.refresh()


## 2段目で自分の駒を押した。選べる駒なら決め、そうでなければ1段目へ戻る。
func press_own(slot: int) -> void:
	if slot in candidates():
		confirm(slot)
	else:
		back()


func confirm(own_slot: int) -> void:
	var s := _screen
	var selection: CardMatchSelection = s.selection
	var foe_side := selection.foe_side
	var foe_slot := selection.foe_slot
	if selection.slot >= 0:
		s._effect_target.confirm_ally(own_slot)
		return
	var from: Vector2 = s._spell_aim.card_center()
	s._spell_aim.hide_card()
	s._effect_strike.note_spell_origin(s.my_side, from)
	s._spell.cast_at(foe_side, foe_slot, own_slot)


## 2段目から1段目へ戻る(他を押す・右クリック)。
func back() -> void:
	var s := _screen
	s.selection.back_to_foe()
	if s.selection.slot < 0:
		s._spell_aim.show_arrow()
		s._spell_aim.set_valid(true)
	s.refresh()


## 盤面を組み直すたび(`CardMatchTargets.refresh()`)。選んだ相手の印と、その駒だけの予測を出し直す。
func sync() -> void:
	var s := _screen
	_clear_forecast()
	_link.clear()
	for view in s._foe_slots:
		view.pinned = false
	var selection: CardMatchSelection = s.selection
	if not selection.is_ally_stage():
		if (
			s._spell_aim.is_showing()
			and not selection.is_targeting()
			and not s._spell_drag.active()
		):
			s._spell_aim.hide_card()
		return
	s.view_at(selection.foe_side, selection.foe_slot).pinned = true
	_show_forecast(-1)


## 2段目で自分の駒の上へカーソルが来た。弧と両方の予測を出す。
func on_hovered(view: CardView) -> void:
	var s := _screen
	if not s.selection.is_ally_stage():
		return
	var slot: int = s._own_slots.find(view)
	if slot < 0 or not slot in candidates():
		return
	_show_forecast(slot)
	_link.show_link(s.view_at(s.selection.foe_side, s.selection.foe_slot), view)


func on_left() -> void:
	if not _screen.selection.is_ally_stage():
		return
	_link.clear()
	_show_forecast(-1)


func _show_forecast(own_slot: int) -> void:
	var s := _screen
	var selection: CardMatchSelection = s.selection
	_clear_forecast()
	var target := {"side": selection.foe_side, "slot": selection.foe_slot}
	if own_slot >= 0:
		target[CardDuelEffects.OWN_SLOT_KEY] = own_slot
	var changes: Array
	if selection.slot < 0:
		changes = SpellForecast.compute(s.state, s.my_side, selection.hand_index, target)
	else:
		changes = SpellForecast.compute_play(
			s.state, s.my_side, selection.hand_index, selection.slot, target
		)
	for change: Dictionary in changes:
		if own_slot < 0 and change["side"] != selection.foe_side:
			continue
		var view: CardView = s.view_at(change["side"], change["slot"])
		view.preview_health = change["health"]
		view.preview_dead = change["dead"]
		view.queue_redraw()
		_forecast_views.append(view)


func _clear_forecast() -> void:
	for view in _forecast_views:
		view.preview_health = -1
		view.preview_dead = false
		view.queue_redraw()
	_forecast_views.clear()
