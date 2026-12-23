class_name CardMatchArrange
extends RefCounted
## 対局画面の部品を、いまの `CardMatchLayout` の座標へ置く(Architecture.md 4.7節)。
## 組み立ての最後と、向きが変わったときに呼ぶ。**置き直すだけで状態は消さない**。
## `CardMatchBuild` と同じく対局画面の private メンバを直に触る(1000行の上限のための切り出し)。

## 名前どうしのあき。隣の駒の名前と続けて読めないように空ける。
const LABEL_GAP := 6.0


static func apply(screen: Control) -> void:
	var layout: CardMatchLayout = screen.layout
	screen._stage.place(layout)
	_place_bands(screen, layout)
	_place_rows(screen, layout)
	_place_buttons(screen, layout)
	place_history(screen, layout)
	screen._status.size = layout.screen_size
	screen._status.queue_redraw()
	screen._damage_assist.place()
	screen._mulligan.apply_layout(layout)
	screen._log.apply_layout(layout)
	screen._reader.hide_now()
	for whole: Control in [screen._hand, screen._surface]:
		whole.size = layout.screen_size
	screen._hand.rearrange()
	screen._feed.apply_layout(layout)
	screen._pile.apply_layout(layout)
	screen._emote.apply_layout(layout)
	screen._tutorial.apply_layout(layout)
	if screen._replay != null:
		screen._replay.apply_layout(layout)
	# 揺れの基準位置を取り直す(位置が変わった砂丘と駒を元の位置へ戻さないように)。
	var shaken: Array[Control] = screen._stage.shaken()
	shaken.append_array(screen._foe_slots)
	shaken.append_array(screen._own_slots)
	screen._shake.bind(shaken)
	if screen.state != null:
		screen.refresh()


## 直前の手の列とソロモードの札。縦のソロモードでは列の3件目の場所を札に譲る(GameDesign.md 9章「縦の対局画面」)。
## ソロモードの対局を始めた・終えたときにも呼ぶ。
static func place_history(screen: Control, layout: CardMatchLayout) -> void:
	var solo: bool = screen._solo != null and screen._solo.active()
	screen._history.set_layout(layout, 1 if solo and layout.portrait else 0)
	if screen._solo != null:
		screen._solo.apply_layout(layout)


## 相手の帯は空の上、自分の帯は砂の上に字を置く。
static func _place_bands(screen: Control, layout: CardMatchLayout) -> void:
	var palette := SandPalette.today()
	screen._foe_bar.place(MatchBandPlan.foe(layout.portrait), palette.text, palette.soft)
	screen._own_bar.place(MatchBandPlan.own(layout.portrait), palette.ink, palette.ink_soft)
	for band: MatchInfoBand in [screen._foe_bar, screen._own_bar]:
		band.grains = screen._stage.tools.grains
	screen._flip_beam.stage = screen._stage.tools
	screen.effects.use_stage(screen._stage.tools)
	screen._effect_strike.use_stage(screen._stage.tools)


static func _place_rows(screen: Control, layout: CardMatchLayout) -> void:
	var tools: SandStage = screen._stage.tools
	for opponent: bool in [true, false]:
		var views: Array[CardView] = screen._foe_slots if opponent else screen._own_slots
		var row_scale := layout.row_scale(opponent)
		# 奥の列も、数字と名前は手前の列と同じ大きさで読ませる。
		var even := layout.piece_scale / row_scale
		for i in MatchState.BOARD_SIZE:
			var view := views[i]
			view.position = layout.slot_position(opponent, i)
			view.base_scale = row_scale
			view.stat_scale = layout.stat_scale * layout.stat_text_factor() * even
			view.stat_spread = layout.stat_spread
			view.label_scale = layout.label_scale * even
			view.label_room = (layout.row_pitch(opponent) - LABEL_GAP) / row_scale
			view.stage = tools
			view.ground = tools.foe if opponent else tools.own
			view.feet.lay_floor(screen._stage.floor_layer)


static func _place_buttons(screen: Control, layout: CardMatchLayout) -> void:
	var flip: SandSlab = screen._flip_button
	flip.custom_minimum_size = layout.flip_button_size
	flip.size = layout.flip_button_size
	flip.font_size = layout.flip_button_font
	flip.reach = layout.flip_button_reach
	var back: SandSlab = screen._back_button
	back.position = layout.menu_rect.position
	back.custom_minimum_size = layout.menu_rect.size
	back.size = layout.menu_rect.size
	back.font_size = layout.menu_font
	screen._menu.apply(layout)
