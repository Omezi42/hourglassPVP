extends "res://tools/record_pv.gd"
## 対局画面を横(1280x720)と縦(720x1280)の両方で撮る(Architecture.md 4.7節)。中盤の盤面を
## SubViewport の中で組み、縦は `ScreenOrientation.force_portrait_for_test()` で並べ直す。
## 縦画面の確認用。撮った絵の良し悪しは人が判断する(CLAUDE.md)。
##
## 実行(実際の描画結果を読むため --headless は付けない):
##   godot --path . res://tools/capture_match_layout.tscn -- <出力先フォルダ> [モード]
## モード: both(既定)/ landscape / portrait / overlays / panels / results / log / menu / a11y
## a11y の後に large を付けると文字の大きさ「大」で撮る(`user://` の設定は変えない)。
## overlays は縦で、重ね物(ソロモードの札・再生の操作)を1枚ずつ撮る。
## panels は縦で、マリガン(先手3枚・後手4枚)を1枚ずつ撮る。
## results は横と縦で、対局とパズルの結果の場面(勝ち・負け)を1枚ずつ撮る。
## log は横と縦で、7ターンぶんの対局ログを撮る。
## menu は横と縦で、右下の「メニュー」を開いた盤面と、そこから開いた音量の窓を撮る。

const SETTLE_SECONDS := 0.8
const RESULT_SECONDS := 2.6
const SETTLE_FRAMES := 4
## [自分の番か, [[種別, 自分の側に起きたか, カードid, 値], …]]
const LOG_TURNS := [
	[true, [["play", true, ["lance"]]]],
	[
		false,
		[
			["play", false, ["sand"]],
			["time_up", false, [], {"heading": "時間切れ", "reason": "1回目。3回で敗北"}],
		]
	],
	[true, [["play", true, ["wall"]]]],
	[
		false,
		[
			["cast", false, ["tempest"]],
			["death", true, ["glass"]],
			["flip_right", true, ["wall"], {"attack": 3, "health": 8}],
			["attack", false, ["sand"]],
			["damage", true, [], {"amount": 2, "left": 17}],
			["heal", false, [], {"amount": 2, "left": 12}],
		]
	],
	[
		true,
		[
			["play", true, ["hammer"]],
			["attack", true, ["lance", "sand"]],
			["death", false, ["sand"]],
			["attack", true, ["wall"]],
			["damage", false, [], {"amount": 3, "left": 9}],
		]
	],
	[false, []],
]

var _stage: SubViewport
var _out_dir := ""
var _which := "both"


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	_which = args[1] if args.size() > 1 else "both"
	var portrait_only := _which in ["portrait", "overlays", "panels"]
	ScreenOrientation.force_portrait_for_test(portrait_only)
	CardMatchLayout.choose(portrait_only)
	_stage = SubViewport.new()
	_stage.size = ScreenOrientation.base_size()
	_stage.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(_stage)
	var preview := TextureRect.new()
	preview.texture = _stage.get_texture()
	preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	preview.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	preview.anchor_right = 1.0
	preview.anchor_bottom = 1.0
	add_child(preview)
	await super._ready()


func _screen_host() -> Node:
	return _stage


func _start_audio() -> void:
	pass


func _build_captions() -> void:
	pass


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	_out_dir = args[0] if not args.is_empty() else "user://match_layout"
	DirAccess.make_dir_recursive_absolute(_out_dir)
	_setup_match()
	match_screen.visible = true
	_dress_board()
	if _which == "overlays":
		await _shoot_overlays()
		get_tree().quit()
		return
	if _which == "panels":
		await _shoot_panels()
		get_tree().quit()
		return
	if _which == "results":
		for portrait: bool in [false, true]:
			await _shoot_results(portrait)
		get_tree().quit()
		return
	if _which == "log":
		_fill_log()
		for portrait: bool in [false, true]:
			_turn(portrait)
			match_screen.battle_log().set_open(true)
			await _shoot(portrait, "log_%s.png" % ("portrait" if portrait else "landscape"))
		get_tree().quit()
		return
	if _which == "menu":
		for portrait: bool in [false, true]:
			await _shoot_menu("portrait" if portrait else "landscape", portrait)
		get_tree().quit()
		return
	if _which == "a11y":
		await _shoot_a11y()
		get_tree().quit()
		return
	if _which != "portrait":
		await _shoot(false, "match_landscape.png")
	if _which != "landscape":
		await _shoot(true, "match_portrait.png")
	get_tree().quit()


func _turn(portrait: bool) -> void:
	ScreenOrientation.force_portrait_for_test(portrait)
	_stage.size = ScreenOrientation.base_size()
	match_screen.apply_orientation(portrait)
	match_screen.refresh()


func _shoot(portrait: bool, file_name: String) -> void:
	_turn(portrait)
	await _wait(SETTLE_SECONDS)
	for i in SETTLE_FRAMES:
		await RenderingServer.frame_post_draw
	var path := _out_dir.path_join(file_name)
	_stage.get_texture().get_image().save_png(path)
	print("SAVED=%s" % path)


func _dress_board() -> void:
	_clear_board()
	var my := match_screen.my_side
	var foe := MatchState.other_side(my)
	_unit(my, 0, "lock", 5, 2)
	_unit(my, 1, "lance", 2, 5)
	_unit(my, 2, "sand", 4, 3)
	_unit(my, 4, "wall", 6, 1)
	_unit(foe, 1, "drill", 3, 4)
	_unit(foe, 2, "poison", 5, 2)
	_unit(foe, 3, "glass", 1, 4)
	_unit(foe, 5, "sword", 4, 2)
	match_screen.state.hp[my] = 14
	match_screen.state.hp[foe] = 9
	match_screen.state.current_turn = my
	_dress_hand(HAND_IDS)
	var history := match_screen._history
	history._push(foe, "設置", _card("sword"))
	history._push(my, "本体へ攻撃", _card("lance"))
	history._push(foe, "反転", _card("glass"))
	history._push(my, "砂術", _card("tempest"))
	history._appear = 1.0


func _shoot_menu(tag: String, portrait: bool) -> void:
	_turn(portrait)
	match_screen._menu.toggle()
	await _settle()
	_save("menu_%s.png" % tag)
	match_screen._menu.volume_item.pressed.emit()
	await _settle()
	_save("volume_%s.png" % tag)
	match_screen._menu.hide_all()


## 色覚と文字の大きさの確認用(GameDesign.md 9章)。相手の列に守護を置き、自分の駒で攻撃の対象を
## 選んでいる盤面(選択・対象の輪と守護の輪が並ぶ)と、読む札を出した盤面を横・縦で撮る。
## 文字の大きさは呼び出し側の設定(`TextSize`)のまま撮る。
func _shoot_a11y() -> void:
	var args := OS.get_cmdline_user_args()
	TextSize.set_for_test(args.size() > 2 and args[2] == "large")
	var my := match_screen.my_side
	var foe := MatchState.other_side(my)
	_unit(foe, 0, "guard", 4, 2)
	_unit(foe, 4, "shield", 3, 1)
	for portrait in [false, true]:
		var tag := "portrait" if portrait else "landscape"
		match_screen._selection.clear()
		match_screen._selection.select_board(1)
		await _shoot(portrait, "a11y_target_%s.png" % tag)
		match_screen._selection.clear()
		match_screen.refresh()
		match_screen._reader.show_card(_card("anchor"))
		await _settle()
		_save("a11y_detail_%s.png" % tag)
		match_screen._reader.hide_now()
		await _shoot_band(portrait, "a11y_band_%s.png" % tag)


## すなえるの言葉を、台本の中で最も長い文と「つぎへ」で出す。
func _shoot_band(portrait: bool, file_name: String) -> void:
	var voice := match_screen._tutorial._voice
	voice.go(TutorialVoice.Place.BOARD, portrait)
	match_screen._tutorial.visible = true
	voice.say(_longest_tutorial_text(), true)
	await _settle()
	_save(file_name)
	match_screen._tutorial.visible = false
	match_screen.apply_orientation(portrait)


## 説明(「つぎへ」と並ぶ)のうち、1行がいちばん長い文。
func _longest_tutorial_text() -> String:
	var data: TutorialScriptData = load(TutorialScriptData.RESOURCE_PATH)
	var longest := ""
	var width := 0
	for step: Dictionary in data.steps:
		for line in str(step.get("done", "")).split("\n"):
			if line.length() > width:
				width = line.length()
				longest = str(step["done"])
	return longest


func _settle() -> void:
	await _wait(SETTLE_SECONDS)
	for i in SETTLE_FRAMES:
		await RenderingServer.frame_post_draw


func _save(file_name: String) -> void:
	var path := _out_dir.path_join(file_name)
	_stage.get_texture().get_image().save_png(path)
	print("SAVED=%s" % path)


func _shoot_overlays() -> void:
	var solo := match_screen._solo
	var plaque := solo._plaque
	var gate := SoloGateLibrary.find_by_id("empty_board")
	solo._challenge = SoloChallenge.at_gate(gate, SoloChallenge.Level.EXPERT, [])
	plaque.start(solo._challenge)
	plaque._goal_lead = "相手の場に あと"
	plaque._goal_value = 3
	plaque._goal_tail = "体"
	await _shoot(true, "overlay_solo.png")
	solo._challenge = null
	plaque.close()
	CardMatchArrange.place_history(match_screen, match_screen.layout)

	match_screen._interactive = false
	var replay := CardMatchReplay.new()
	match_screen._replay = replay
	match_screen.add_child(replay)
	replay.apply_layout(match_screen.layout)
	replay.visible = true
	replay._counter.text = "12/40"
	match_screen.refresh()
	await _shoot(true, "overlay_replay.png")


func _shoot_panels() -> void:
	var mulligan := match_screen._mulligan
	var hands := [
		HAND_IDS.slice(0, MatchState.FIRST_PLAYER_HAND),
		HAND_IDS.slice(0, MatchState.SECOND_PLAYER_HAND)
	]
	for ids: Array in hands:
		var cards: Array = []
		for id in ids:
			cards.append(_card(id))
		mulligan.show_hand(cards, ids.size() == MatchState.FIRST_PLAYER_HAND, true)
		mulligan._picked[1] = true
		mulligan._refresh(false)
		mulligan._place_cards()
		await _shoot(true, "mulligan_%d.png" % ids.size())
	mulligan.close(true)


## 攻撃・反転権・砕けた器・時間切れ・何もしていない最新のターンが1度に見える記録。
func _fill_log() -> void:
	var my := match_screen.my_side
	var foe := MatchState.other_side(my)
	var log := match_screen.battle_log()
	log.clear()
	log._last_hp = {my: 17, foe: 9}
	for turn: Array in LOG_TURNS:
		var side := my if turn[0] else foe
		log._on_turn_started(side)
		for row: Array in turn[1]:
			var cards: Array = []
			for id: String in row[2]:
				cards.append(_card(id))
			var facts: Dictionary = row[3] if row.size() > 3 else {}
			log._append("", row[0], my if row[1] else foe, -1, cards, facts)


## 結果の場面。勝ちと負け、パズルのクリアと失敗。
func _shoot_results(portrait: bool) -> void:
	var suffix := "portrait" if portrait else "landscape"
	var state := match_screen.state
	var foe := MatchState.other_side(match_screen.my_side)
	for won: bool in [true, false]:
		state.winner = match_screen.my_side if won else foe
		state.hp[match_screen.my_side] = 14 if won else 0
		state.hp[foe] = 0 if won else 9
		var outcome := CardMatchResult.Outcome.new()
		outcome.state = state
		outcome.my_side = match_screen.my_side
		outcome.next = CardMatchResult.Next.REMATCH
		outcome.can_change_deck = true
		outcome.names = ["あなた", "CPU"]
		outcome.decider = MatchDecider.new()
		outcome.decider.card = _card("hammer" if won else "poison")
		outcome.decider.how = MatchDecider.How.ATTACK
		outcome.reward = MatchReward.new()
		outcome.reward.gold = 30
		outcome.reward.add_parts(["明日来ると", "100砂金", "はじめの7日 3/7"])
		outcome.rules_hint = not won
		await _shoot_result(
			match_screen._result, outcome, portrait, "result_%s_%s.png" % [won, suffix]
		)
		var solved := CardChallengeResult.Outcome.new()
		solved.cleared = won
		solved.card = outcome.decider.card
		solved.eyebrow = "リーサルパズル"
		solved.stage_name = "第3問 守りの向こう"
		solved.summary_lead = "相手のHP" if won else "相手のHP あと"
		solved.summary_value = 12 if won else 3
		solved.summary_tail = "を削りきった" if won else ""
		solved.tray_title = "ヒント"
		solved.tray_text = "守護を持つ駒を先にどかせば、残りの駒はまっすぐ相手へ届く"
		solved.next_label = "次の問題へ" if won else ""
		solved.reward = StageReward.new()
		solved.reward.gold = 50
		solved.reward.card_set_id = CardSetLibrary.purchasable_ids()[0]
		solved.reward.icon_id = UserProfileLibrary.DEFAULT_ICON_ID
		await _shoot_result(
			match_screen._puzzle._panel, solved, portrait, "challenge_%s_%s.png" % [won, suffix]
		)


func _shoot_result(
	scene: ResultScene, outcome: RefCounted, portrait: bool, file_name: String
) -> void:
	_turn(portrait)
	scene.call("show_for", outcome)
	await _wait(RESULT_SECONDS)
	await _shoot(portrait, file_name)
	scene.visible = false
