class_name TutorialParts
extends RefCounted
## 誘導対局で、いまの盤面に使わない部品を隠す(GameDesign.md 18章「画面にはその盤面で使うものだけを出す」)。
## 使うかどうかは台本の手の種類から決め、盤面ごとの表は持たない。


## `CardMatchScreen.refresh()` の最後に呼ぶ(部品の出し消しはその手前で毎回決め直されるため)。
static func apply(screen: Control) -> void:
	var tutorial: CardMatchTutorial = screen._tutorial
	if tutorial == null or not tutorial.ran_this_match:
		return
	for part: Control in [
		screen._own_bar,
		screen._action_panel,
		screen._clock_dial,
		screen._log_button,
		screen._surrender_button,
		screen._coin_button,
		screen._emote.button,
		screen._menu.button,
		screen._damage_assist,
		screen._history,
		screen._feed,
	]:
		part.visible = false
	screen._hand_panel.visible = tutorial.uses("play")
	screen._backdrop.show_shadows(screen._hand_panel.visible, false)
	screen._end_turn_button.visible = tutorial.uses("end_turn")
	if not tutorial.uses("flip_right"):
		screen._flip_right.hide_parts()
	_place_foe_bar(screen)


## 誘導対局を抜けるとき、`refresh()` が決め直さない部品だけを元へ戻す。
static func restore(screen: Control) -> void:
	for part: Control in [screen._own_bar, screen._hand_panel, screen._history, screen._feed]:
		part.visible = true
	var layout: CardMatchLayout = screen.layout
	screen._clock_dial.visible = not layout.portrait
	screen._action_panel.visible = layout.action_panel_rect.has_area()
	screen._backdrop.show_shadows(true, true)
	screen._foe_bar.hp_only = false
	screen._foe_bar.position = layout.foe_bar_position


## 相手の帯は名前とHPだけにする。縦はマナの段と直前の手の列が空くぶん、卓のすぐ上まで下げる。
static func _place_foe_bar(screen: Control) -> void:
	var layout: CardMatchLayout = screen.layout
	screen._foe_bar.hp_only = true
	if layout.portrait:
		screen._foe_bar.position.y = (
			layout.table_rect.position.y
			- CardMatchLayout.PORTRAIT_GAP
			- PlayerInfoBar.BAR_HEIGHT * layout.bar_scale
		)
