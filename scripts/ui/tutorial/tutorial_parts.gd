class_name TutorialParts
extends RefCounted
## 誘導対局で、いまの盤面に使わない部品を隠す(GameDesign.md 18章「画面にはその盤面で使うものだけを出す」)。
## 使うかどうかは台本の手の種類と始まりの局面から決め、盤面ごとの表は持たない。


## `CardMatchScreen.refresh()` の最後に呼ぶ(部品の出し消しはその手前で毎回決め直されるため)。
static func apply(screen: Control) -> void:
	var tutorial: CardMatchTutorial = screen._tutorial
	if tutorial == null or not tutorial.ran_this_match:
		return
	for part: CanvasItem in _unused(screen) + [screen._clock_dial, screen._coin_button]:
		part.visible = false
	screen._menu.hide_all()
	screen._foe_bar.hp_only = true
	screen._hand.visible = tutorial.uses("play")
	screen._end_turn_button.visible = tutorial.uses("end_turn")
	screen._flip_right.mark.visible = tutorial.uses("flip_right")
	_level_pits(screen, tutorial)


## 誘導対局を抜けるとき、`refresh()` が決め直さない部品だけを元へ戻す。
static func restore(screen: Control) -> void:
	for part: CanvasItem in _unused(screen) + [screen._hand]:
		part.visible = true
	screen._foe_bar.hp_only = false
	for view: CardView in screen._foe_slots + screen._own_slots:
		view.feet.layer.modulate.a = 1.0


## どの盤面でも出さない部品。
static func _unused(screen: Control) -> Array[CanvasItem]:
	return [screen._own_bar, screen._damage_assist, screen._history, screen._feed]


## くぼみは、始まりの局面で駒がいた所と、これから駒を置ける所にだけ残す。
static func _level_pits(screen: Control, tutorial: CardMatchTutorial) -> void:
	for slot in MatchState.BOARD_SIZE:
		var own_shown := tutorial.uses("play") or tutorial.had_unit(true, slot)
		var foe_shown := tutorial.had_unit(false, slot)
		screen._own_slots[slot].feet.layer.modulate.a = float(own_shown)
		screen._foe_slots[slot].feet.layer.modulate.a = float(foe_shown)
