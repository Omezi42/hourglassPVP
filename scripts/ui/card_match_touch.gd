class_name CardMatchTouch
extends RefCounted
## 盤面と手札を押す/ドラッグする操作の受け口(GameDesign.md 9章)。
##
## `card_match_screen.gd` が1000行の上限に達しているため切り出した(`CardMatchSpell` と
## 同じ流儀)。**押した先で何が起きるかの分岐だけ**を持ち、実際の適用は
## `MatchState` へ、対象選択の段取りは `CardMatchSpell` / `CardMatchEffectTarget` /
## `CardMatchFlipRight` へ渡す。

var _screen: Control
## 攻撃ドラッグの指が指している相手(`CardMatchSelection.NO_HOVER` / `FACE` / 相手の枠)。
var _aim_target := CardMatchSelection.NO_HOVER


func _init(screen: Control) -> void:
	_screen = screen


func on_hand_pressed(view: CardView) -> void:
	var index: int = _screen._hand_views.find(view)
	if index < 0 or not _screen._my_turn():
		return
	# 選んでいる札をもう一度押したら取り消す(GameDesign.md 9章)。
	var sel: CardMatchSelection = _screen.selection
	if sel.is_hand(index) or (sel.is_targeting() and sel.slot < 0 and sel.hand_index == index):
		_screen._pointer.cancel_selection()
		_screen.refresh()
		return
	if not view.enabled:
		_refuse(view, index)
		return
	# 砂術はドラッグでしか撃たない(GameDesign.md 9章)。押しても何も選ばない。
	if MatchDeckTop.card_at(_screen.state, _screen.my_side, index).is_spell:
		return
	if not _screen._tutorial.gate_hand_select(index):
		return
	if not _screen.state.can_play(_screen.my_side, index):
		return
	_screen.selection.select_hand(index)
	_screen.refresh()


## 出せない札を押した(GameDesign.md 9章):札が首を振り、マナが足りないなら足りないピップを赤く光らせる。
func _refuse(view: CardView, index: int) -> void:
	_screen._hand_layout.refuse(view)
	var card: CardData = MatchDeckTop.card_at(_screen.state, _screen.my_side, index)
	_screen._own_bar._fx.flash_short(_screen.state.play_cost(_screen.my_side, card))


## 手札を空き枠へドラッグして出す(GameDesign.md 9章)。押して枠を選ぶ経路と同じ
## `_play_selected()` へ合流させ、設置効果の対象選択も同じように働くようにする。
func on_slot_drop(source: CardView, slot: int) -> void:
	var index: int = _screen._hand_views.find(source)
	if index < 0 or not _screen._my_turn():
		return
	if _screen._spell_drag.active():
		_screen._spell_drag.drop(_screen.my_side, slot)
		return
	if _screen.state.board[_screen.my_side][slot] != null:
		return
	if not _screen._tutorial.gate_hand_select(index):
		return
	if not _screen.state.can_play(_screen.my_side, index):
		return
	# 放した座標を控えておく。台座の中心へ短く滑ってから着地する
	# (GameDesign.md 9章「対局画面の手触り」)。クリックで枠を選んだ場合は控えないため、
	# その場合は従来どおり滑らずに着地する。
	_screen.selection.select_hand(index)
	_play_selected(slot, _screen.get_global_mouse_position())


## 手札を掴んだ瞬間、押して選んだのと同じ状態にする(GameDesign.md 9章)。砂時計なら空き枠が光った
## 状態で運べる。砂術の構えは `CardMatchSpellDrag` が受け持つ。
func on_hand_drag_started(view: CardView) -> void:
	var index: int = _screen._hand_views.find(view)
	if index < 0 or not _screen._my_turn() or not _screen._tutorial.gate_hand_select(index):
		return
	_screen._hand_layout.hold(view, true)
	_screen._hide_detail()
	if _screen.state.can_cast(_screen.my_side, index):
		_screen._spell_drag.begin(view, index)
		return
	if _screen.state.can_play(_screen.my_side, index):
		_screen.selection.select_hand(index)
		_screen.refresh()


## 手札のドラッグが終わった。落とし先で出せなかった(選択が掴んだときのまま残っている)なら
## 取り消す。出した札が設置効果の対象選択へ進んだ場合(置く枠が決まっている)は残す。
func on_hand_drag_ended(view: CardView) -> void:
	# 撃ったかどうかを先に決める。撃って手札が減っていれば、札は手札へ戻らない(`hold()`)。
	_screen._spell_drag.end()
	_screen._hand_layout.hold(view, false)
	var index: int = _screen._hand_views.find(view)
	var sel: CardMatchSelection = _screen.selection
	var holding: bool = (
		sel.is_hand(index)
		or (
			sel.is_targeting()
			and not sel.is_ally_stage()
			and sel.slot < 0
			and sel.hand_index == index
		)
	)
	if index < 0 or not holding:
		return
	_screen._pointer.cancel_selection()
	_screen.refresh()


## 手札の札が相手の場・相手のHP帯へ落とされた。砂術だけが意味を持つ。
func _drop_hand_on_foe(source: CardView, slot: int) -> bool:
	var index: int = _screen._hand_views.find(source)
	if index < 0:
		return false
	if _screen._my_turn() and _screen._spell_drag.active():
		_screen._spell_drag.drop(MatchState.other_side(_screen.my_side), slot)
	return true


func on_own_slot_pressed(view: CardView) -> void:
	var slot: int = _screen._own_slots.find(view)
	if slot < 0 or not _screen._my_turn():
		return
	if _screen.selection.is_flip_right():
		if _screen._tutorial.gate_flip_right_target(_screen.my_side, slot):
			_screen._flip_right.use_at(_screen.my_side, slot)
		return
	if _screen.selection.is_targeting():
		_handle_own_targeting(slot)
		return
	if _screen.selection.is_hand_selection():
		# 上書き設置は行わないため、埋まっている枠は選べない。
		if _screen.state.board[_screen.my_side][slot] == null:
			_play_selected(slot)
		return
	if _screen.state.board[_screen.my_side][slot] == null:
		_screen._pointer.cancel_selection()
	elif _screen._tutorial.gate_board_select(slot):
		_screen.selection.select_board(slot)
	_screen.refresh()


## 対象選択中に自分の場を押したとき(砂術の味方対象 / 設置効果の味方対象)。
func _handle_own_targeting(slot: int) -> void:
	if _screen.selection.is_ally_stage():
		_screen._targets.ally.press_own(slot)
		return
	if _screen.state.board[_screen.my_side][slot] == null:
		_screen._pointer.cancel_selection()
		_screen.refresh()
		return
	var card: CardData = MatchDeckTop.card_at(
		_screen.state, _screen.my_side, _screen.selection.hand_index
	)
	if _screen._effect_target.target_side(card) == _screen.my_side:
		# 条件を満たさない駒は光らせておらず、押しても何も起きない(選択は保つ)。
		if not CardMatchEffectTarget.can_target(_screen.state, card, _screen.my_side, slot):
			return
		# 味方1体を対象に取る砂術は、自分の駒を押して確定する。
		if _screen.selection.slot < 0:
			_screen._spell.cast_at(_screen.my_side, slot)
		else:
			# 味方1体を対象に取る設置効果(ハロー/ピボット等)。
			_screen._effect_target.confirm(_screen.my_side, slot)
		return
	_screen.selection.clear()
	_screen.refresh()


func on_foe_slot_pressed(view: CardView) -> void:
	var slot: int = _screen._foe_slots.find(view)
	if slot < 0 or not _screen._my_turn():
		return
	if _screen.selection.is_flip_right():
		var foe_side := MatchState.other_side(_screen.my_side)
		if _screen._tutorial.gate_flip_right_target(foe_side, slot):
			_screen._flip_right.use_at(foe_side, slot)
		return
	if _screen.selection.is_targeting():
		_handle_foe_targeting(slot)
		return
	if _screen.selection.is_board_selection():
		if not _refuse_target(_screen.selection.slot, slot):
			_attack(_screen.selection.slot, slot)


## 守護がいて狙えない駒を押した(GameDesign.md 9章): その駒が首を振り、守護の駒の輪が明滅する。
## 返事をしたら true。攻撃できない理由が守護でないとき(攻撃済みなど)は何も返さない。
func _refuse_target(slot: int, target_slot: int) -> bool:
	var state: MatchState = _screen.state
	var my_side: int = _screen.my_side
	var attacker: CardInstance = state.board[my_side][slot]
	if (
		attacker == null
		or not attacker.can_attack()
		or state.can_attack(my_side, slot, target_slot)
	):
		return false
	var foe := MatchState.other_side(my_side)
	if state.board[foe][target_slot] == null:
		return false
	RefuseShake.play_in_place(_screen.view_at(foe, target_slot))
	for guard_slot in MatchState.BOARD_SIZE:
		var unit: CardInstance = state.board[foe][guard_slot]
		if unit != null and unit.has_keyword(CardEnums.Keyword.GUARD):
			_screen.view_at(foe, guard_slot).blink_guard()
	return true


## 自分の駒をドラッグで掴んだ瞬間、押して選んだのと同じ状態にする(GameDesign.md 9章)。
## 狙える相手が光り、相打ちの予測が出た状態で運べる。**駒の中心から指先へ矢印を引く**
## (同章「対局画面の手触り」)。
func on_own_slot_drag_started(view: CardView) -> void:
	var slot: int = _screen._own_slots.find(view)
	if slot < 0 or not _screen._my_turn() or _screen.state.board[_screen.my_side][slot] == null:
		return
	if not _screen._tutorial.gate_board_select(slot):
		return
	_screen.selection.select_board(slot)
	_screen._hide_detail()
	_screen.refresh()
	_screen.drag_arrow.begin(CardFlipBeam.unit_center(view))


## ドラッグを放した/取り消した(GameDesign.md 9章「対局画面の手触り」)。矢印を消し、狙いを戻す。
func on_own_slot_drag_ended(_view: CardView) -> void:
	_screen.drag_arrow.end()
	_aim_at(CardMatchSelection.NO_HOVER)


## 毎フレーム(`CardMatchScreen._process()`)。Godot はドラッグ中に `mouse_entered` を配らないため、
## 攻撃ドラッグの指が狙える相手の上にあるかを自分で見て、押して選ぶ経路と同じ身構え・予測・矢印の
## 吸着に合流させる(`CardMatchSpellDrag.tick()` と同じ流儀)。
func tick_attack_drag() -> void:
	if not _screen.drag_arrow.is_active():
		return
	_aim_at(_attack_target_under(_screen.get_global_mouse_position()))


## 指の下にある、狙える相手。相手の駒は光っている(`selected`)ものだけ、HP帯は狙えるときだけ。
func _attack_target_under(point: Vector2) -> int:
	for slot in MatchState.BOARD_SIZE:
		var view: CardView = _screen.view_at(MatchState.other_side(_screen.my_side), slot)
		if view.visible and view.selected and view.card != null and _holds(view, point):
			return slot
	if _screen.foe_bar.targetable and _holds(_screen.foe_bar, point):
		return CardMatchSelection.FACE
	return CardMatchSelection.NO_HOVER


func _holds(control: Control, point: Vector2) -> bool:
	var local := control.get_global_transform().affine_inverse() * point
	return Rect2(Vector2.ZERO, control.size).has_point(local)


func _aim_at(target: int) -> void:
	if target == _aim_target:
		return
	_aim_target = target
	_screen._targets.on_left()
	_screen._pointer.set_hover_target(target)
	if target >= 0:
		var view: CardView = _screen.view_at(MatchState.other_side(_screen.my_side), target)
		_screen._targets.on_hovered(view)
		_screen.drag_arrow.set_aim(true, CardFlipBeam.unit_center(view))
	else:
		var on_face := target == CardMatchSelection.FACE
		_screen.drag_arrow.set_aim(
			on_face, _screen.foe_bar.hp_badge_global_center() if on_face else Vector2.INF
		)


## 自分の駒を相手の駒へ落として攻撃する。押して選ぶ経路と同じ `_attack()` へ合流させる。
func on_foe_slot_drop(source: CardView, slot: int) -> void:
	if _drop_hand_on_foe(source, slot):
		return
	_attack(_screen._own_slots.find(source), slot)


## 自分の駒を相手のHP帯へ落として本体を殴る。
func on_face_drop(source: CardView) -> void:
	if _drop_hand_on_foe(source, -1):
		return
	_attack(_screen._own_slots.find(source), -1)


func _attack(slot: int, target_slot: int) -> void:
	if slot < 0 or not _screen._my_turn():
		return
	if not _screen.state.can_attack(_screen.my_side, slot, target_slot):
		return
	if not _screen._tutorial.gate_attack_target(target_slot):
		return
	_screen.drag_arrow.end(true)
	# **ここで `_screen.refresh()` を呼んではいけない。**攻撃は `_perform()` の中で
	# `CardMatchStrike` が演出を組み、盤面の再同期(`refresh()`)は演出が当たって
	# 台座へ戻りきった `on_strike_finished()` まで自然に遅延される。ここで
	# 即座に呼び直すと、`MatchAction.apply()` で既に更新済みの盤面(破壊された駒が
	# `null` になった状態)を演出の最中に読み直してしまい、**攻撃側・防御側の
	# どちらも、実際に当たるより前に消えて見える**(実際にこれで踏んだ)。
	_screen._perform(MatchAction.attack(_screen.my_side, slot, target_slot))
	_screen.selection.clear()
	_screen._hide_detail()


## 対象選択中に相手の場を押したとき(砂術の相手対象 / 設置効果の相手対象)。
func _handle_foe_targeting(slot: int) -> void:
	if _screen.selection.is_ally_stage():
		_screen._targets.ally.back()
		return
	var foe := MatchState.other_side(_screen.my_side)
	var card: CardData = MatchDeckTop.card_at(
		_screen.state, _screen.my_side, _screen.selection.hand_index
	)
	if not CardMatchEffectTarget.can_target(_screen.state, card, foe, slot):
		return
	# slot が -1 のままなら砂術(置く枠を持たない)。
	if _screen.selection.slot < 0:
		_screen._spell.choose(foe, slot)
		return
	# 味方1体を対象に取る設置効果は相手の場を押しても確定しない
	# (自分の場を押させる。`_handle_own_targeting()` 側で処理する)。
	if _screen._effect_target.target_side(card) != foe:
		return
	_screen._effect_target.confirm(foe, slot)


func on_face_pressed() -> void:
	if _screen.selection.is_ally_stage():
		_screen._targets.ally.back()
		return
	if _screen.selection.is_targeting():
		var card: CardData = MatchDeckTop.card_at(
			_screen.state, _screen.my_side, _screen.selection.hand_index
		)
		if not CardMatchEffectTarget.can_target_face(card):
			return
		var foe := MatchState.other_side(_screen.my_side)
		if _screen.selection.slot < 0:
			_screen._spell.cast_at(foe, -1)
		else:
			_screen._effect_target.confirm(foe, -1)
		return
	if _screen.selection.is_board_selection():
		_attack(_screen.selection.slot, -1)


## 相手1体・味方1体を対象に取る設置効果は、出す前に対象を選ばせる(GameDesign.md 9章)。
## 対象がいなければ選ばせる意味がないため、そのまま出す(`CardMatchEffectTarget` が判断する)。
## 駒が台座へ滑り出す位置は、ドラッグなら放した位置、押して枠を選んだなら手札の札の中心。
func _play_selected(slot: int, drop_at := Vector2.INF) -> void:
	# 出す前に手札の位置を控える(GameDesign.md 9章「対局画面の手触り」)。出た瞬間には
	# もう手札から消えているため、支払いのピップが吸い込まれる先と駒が滑り出す位置を
	# いまのうちに渡しておく。
	var hand_index: int = _screen.selection.hand_index
	if hand_index >= 0 and hand_index < _screen._hand_views.size():
		var view: CardView = _screen._hand_views[hand_index]
		var center := view.get_global_transform() * (view.size * 0.5)
		_screen.effects.queue_spend_origin(_screen.my_side, center)
		var origin := center if drop_at == Vector2.INF else drop_at
		_screen.effects.queue_drop_origin(_screen.my_side, slot, origin)
	_screen._effect_target.begin(hand_index, slot)
