class_name CardMatchBuild
extends RefCounted
## 対局画面の組み立てのうち、**作って並べるだけで状態を持たない部分**
## (情報帯・盤面の6枠・行動のボタン・盤面へ重ねるモーダル類)。
##
## `CardMatchOnline` / `CardMatchOutcome` と同じく `card_match_screen.gd` が
## 1000行の上限に達したための切り出しで、画面の private メンバを読み書きするのも
## 同じ流儀(Architecture.md 4.0節)。**こちらは対局中に呼ばれないため `_screen` 参照を
## 持たず static で置く**(組み立ては `_build()` から1度きり)。


## 情報帯。位置と大きさは `CardMatchArrange` が置く。
static func make_bar(screen: Control, opponent: bool) -> PlayerInfoBar:
	var bar := PlayerInfoBar.new()
	bar.is_opponent = opponent
	if opponent:
		bar.face_pressed.connect(screen.touch.on_face_pressed)
		bar.drop_handler = screen.touch.on_face_drop
		bar.mouse_entered.connect(screen._pointer.set_hover_target.bind(CardMatchSelection.FACE))
		bar.mouse_exited.connect(screen._pointer.set_hover_target.bind(CardMatchSelection.NO_HOVER))
		bar.gui_input.connect(_on_foe_bar_input.bind(screen, bar))
	bar.graveyard_pressed.connect(screen._on_graveyard_pressed.bind(opponent))
	screen.add_child(bar)
	return bar


## CPU戦の設定「相手の手札を見せる」(GameDesign.md 13章)。手札の山を押したら墓地と同じ一覧で開く。
## 帯(`player_info_bar.gd`)は行数の上限に近いため、分岐をそちらへ足さずにここで受ける。
static func _on_foe_bar_input(event: InputEvent, screen: Control, bar: PlayerInfoBar) -> void:
	var settings: CpuMatchSettings = screen._cpu_settings
	var button := event as InputEventMouseButton
	if (
		screen.state == null
		or button == null
		or button.pressed
		or button.button_index != MOUSE_BUTTON_LEFT
	):
		return
	var foe := MatchState.other_side(screen.my_side)
	# 相手のシビルが場にいる間、山札の一番上は表向き。山の縁が琥珀色になり、押すと見られる(GameDesign.md 9章)。
	if bar.deck_top_open() and bar.deck_pile_rect().has_point(button.position):
		screen._pile.open_pile("相手の山札の一番上", [screen.state.deck[foe][0]])
		return
	# 相手の手札が見えているとき(ゴシップ)・CPU戦の設定で見せるときは、手札の山を押すと開く。
	if not bar.hand_open() and (settings == null or not settings.reveal_hand):
		return
	if not bar.hand_pile_rect().has_point(button.position):
		return
	screen._pile.open_pile("相手の手札", screen.state.hand[foe])


## 盤面の6枠。位置と縮尺は `CardMatchArrange` が置く。
static func make_row(screen: Control, opponent: bool) -> Array[CardView]:
	var views: Array[CardView] = []
	for i in MatchState.BOARD_SIZE:
		var view := CardView.new()
		view.mode = CardView.Mode.BOARD
		view.size = CardView.BOARD_SIZE_PX
		# 縮尺は中心を軸に掛ける(position/size は縮める前の大きさのまま)。
		view.pivot_offset = CardView.BOARD_SIZE_PX * 0.5
		view.pressed.connect(
			screen.touch.on_foe_slot_pressed if opponent else screen.touch.on_own_slot_pressed
		)
		view.hovered.connect(screen._pointer.on_view_hovered)
		view.mouse_exited.connect(screen._pointer.on_view_left)
		# 手札は自分の空き枠へ、場の駒は相手の駒へ落とす(GameDesign.md 9章)。
		if opponent:
			view.drop_handler = screen.touch.on_foe_slot_drop.bind(i)
		else:
			view.drop_handler = screen.touch.on_slot_drop.bind(i)
			view.drag_started.connect(screen.touch.on_own_slot_drag_started)
			view.drag_ended.connect(screen.touch.on_own_slot_drag_ended)
		screen.add_child(view)
		views.append(view)
	return views


## groupを省略すると従来どおり凹んだパネル(wide_text)。ターン終了のように
## 「対局中もっとも頻繁に押す主要な操作」は塗りつぶした真鍮(primary_action)を渡す。
static func add_button(
	screen: Control, label: String, button_size: Vector2, group: String = CodedButton.WIDE_GROUP
) -> Button:
	var button := CodedButton.make_in_group(label, button_size, group)
	screen.add_child(button)
	return button


## 行動の列(GameDesign.md 9章「対局画面の再構築」)の丸いボタン。
static func add_round_button(
	screen: Control, label: String, diameter: float, filled: bool
) -> RoundActionButton:
	var button := RoundActionButton.new(label, diameter, filled)
	screen.add_child(button)
	return button


## 行動の丸ボタン(GameDesign.md 9章)。位置は `CardMatchArrange` が置く。
## 反転権は `CardMatchFlipRight`、エモートは `CardMatchEmote`、時計は `make_clock_dial()` が作る。
static func action_column(screen: Control) -> void:
	screen._coin_button = add_round_button(screen, "コイン", ActionColumnLayout.COIN_DIAMETER, false)
	screen._coin_button.pressed.connect(screen._on_coin_pressed)
	screen._end_turn_button = add_round_button(
		screen, "ターン終了", ActionColumnLayout.TURN_END_DIAMETER, true
	)
	screen._end_turn_button.pressed.connect(screen._on_end_turn_pressed)
	# `_targets` は `_build()` の後に作るため、乗った時点で引く。タッチでは押し込んでいる間だけ出す。
	screen._end_turn_button.mouse_entered.connect(
		func() -> void:
			if not TouchInput.active:
				screen._targets.show_turn_end_forecast()
	)
	screen._end_turn_button.mouse_exited.connect(func() -> void: screen._targets.clear_forecast())
	screen._end_turn_button.button_down.connect(
		func() -> void:
			if TouchInput.active:
				screen._targets.show_turn_end_forecast()
	)
	screen._end_turn_button.button_up.connect(func() -> void: screen._targets.clear_forecast())
	screen._log_button = add_round_button(screen, "ログ", ActionColumnLayout.PILL_SIZE.y, false)
	screen._log_button.width = ActionColumnLayout.PILL_SIZE.x
	screen._log_button.pressed.connect(func() -> void: screen._log.set_open(true))
	screen._surrender_button = add_round_button(screen, "投了", ActionColumnLayout.PILL_SIZE.y, false)
	screen._surrender_button.width = ActionColumnLayout.PILL_SIZE.x
	screen._surrender_button.danger = true
	screen._surrender_button.pressed.connect(screen._on_surrender_pressed)
	# リプレイの戻る導線。反転権と同じ位置(両者は同時に見えない)。
	screen._back_button = add_round_button(
		screen, "戻る", ActionColumnLayout.FLIP_RIGHT_DIAMETER, false
	)
	screen._back_button.pressed.connect(func() -> void: screen.back_pressed.emit())


## 丸い部品(ボタン・時計)の中心を `center` へ合わせる。縮尺は左上を軸に掛かっている前提。
static func center_on(control: Control, center: Vector2) -> void:
	control.position = center - control.size * control.scale * 0.5


## 行動の列の持ち時間の時計(GameDesign.md 9章)。
static func make_clock_dial(screen: Control) -> TurnClockDial:
	var dial := TurnClockDial.new()
	screen.add_child(dial)
	return dial


## 盤面へ重ねるもの。**足す順がそのまま重なる順**になる(後の子ほど手前)。
## 光の筋は駒より手前・ログより背面、ログは結果パネルより手前(GameDesign.md 9章)。
## 終局後は結果パネルが盤面全体を塞ぐため、その上からログを開けないと読み返せない。
static func overlays(screen: Control) -> void:
	screen._flip_beam = CardFlipBeam.new()
	screen.add_child(screen._flip_beam)
	# 攻撃ドラッグの矢印も駒より手前(GameDesign.md 9章「対局画面の手触り」)。
	screen._drag_arrow = CardDragArrow.new()
	screen.add_child(screen._drag_arrow)
	screen._detail = CardMatchDetail.new(screen)
	# 直前の手の列は結果パネル・ログの暗幕より背面(開いている間に板へ触れられないように)。
	screen._history = CardMatchActionHistory.new(screen)
	screen.add_child(screen._history)
	# 構えた砂術の札は「直前の手」の列の上へ重ねる(GameDesign.md 9章「砂術」)。
	screen._spell_aim = CardSpellAim.new()
	screen.add_child(screen._spell_aim)
	# 通信待ちの文言と対象選択の案内は、駒より手前へ出すため独立したノードで描く。
	screen._status = CardMatchStatus.new()
	screen.add_child(screen._status)
	screen._feed = CardMatchTurnFeed.new()
	screen.add_child(screen._feed)
	screen._mulligan = CardMatchMulligan.new()
	screen._mulligan.confirmed.connect(screen._on_mulligan_confirmed)
	screen._mulligan.fan_requested.connect(
		func(shown: bool, duration: float) -> void: screen._hand_layout.fade_fan(shown, duration)
	)
	screen.add_child(screen._mulligan)
	# **誘導対局の帯はマリガンより後に足す**(GameDesign.md 18章)。マリガンの暗幕の下へ
	# 敷くと、いちばん案内が要る最初の画面ですなえるが読めなくなる。
	screen._tutorial = CardMatchTutorial.new(screen)
	screen.add_child(screen._tutorial)
	screen._tutorial.cpu_resumed.connect(screen._cpu_ctl.schedule)
	screen._result = CardMatchResult.new()
	screen._result.home_pressed.connect(func() -> void: screen.back_pressed.emit())
	screen._result.rematch_pressed.connect(screen._cpu_ctl.rematch)
	screen._result.matchmaking_pressed.connect(func() -> void: screen.matchmaking_pressed.emit())
	screen._result.expedition_pressed.connect(func() -> void: screen.expedition_pressed.emit())
	screen._result.rules_pressed.connect(func() -> void: screen.rules_pressed.emit())
	screen._result.log_pressed.connect(func() -> void: screen._log.set_open(true))
	screen.add_child(screen._result)
	screen._log = CardMatchLog.new()
	screen._log.detail = screen._detail
	screen.add_child(screen._log)
	screen._pile = CardPileViewer.new()
	screen.add_child(screen._pile)
	screen._alert = CardMatchAlert.new()
	screen.add_child(screen._alert)
	screen._damage_assist = CardMatchDamageAssist.new(screen)
	screen.add_child(screen._damage_assist)
	screen._puzzle = CardMatchPuzzle.new(screen)
	screen._puzzle.finished.connect(
		func(_cleared: bool) -> void:
			screen._puzzle.close()
			screen.back_pressed.emit()
	)
	screen._solo = CardMatchSolo.new(screen)
	screen._solo.finished.connect(
		func() -> void:
			screen._solo.close()
			screen.back_pressed.emit()
	)


## 誘導対局を始める(GameDesign.md 18章)。台本(`TutorialScriptData`、Architecture.md
## 4.1.5節)の山札を切らずに使い、プレイヤーが先手、CPUの手も台本どおりに指す。
static func start_tutorial(screen: Control) -> void:
	var script: TutorialScriptData = load(TutorialScriptData.RESOURCE_PATH)
	screen.start_cpu_match(script.deck_a(), script.deck_b(), -1, true, script)
	# 相手(CPU)の開始HPだけ台本の値へ差し替える(GameDesign.md 18章「相手のHPは4から」)。
	screen.state.hp[MatchState.other_side(screen.my_side)] = script.foe_start_hp
	screen.refresh_bars()
	screen._tutorial.watch(screen, screen.state, screen.my_side)


## `start_cpu_match()` が誘導対局用に一度だけ立てたフラグを対局へ渡し、すぐ戻す
## (GameDesign.md 18章)。`card_match_screen.gd` が1000行の上限に達しているための切り出し。
static func apply_keep_deck_order(screen: Control, state: MatchState) -> void:
	state.keep_deck_order = screen._keep_deck_order
	screen._keep_deck_order = false
