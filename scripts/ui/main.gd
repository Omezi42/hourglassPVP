class_name Main
extends Control

## 押されてから砂の下で行う重い初回処理を、タイトルの裏で済ませ終えた(`warm_up()`)。
signal warmed

enum Warm { COLD, WARMING, WARM }

## 画面切り替え時のクロスフェード時間。
const SCREEN_FADE_DURATION := 0.18
const TITLE_SCENE := "res://scenes/title_screen.tscn"
const TITLE_NODE := "TitleScreen"
## 対局画面とその部品(約200本)は、型を書くと起動の裏読み込みに入りタイトルを待たせるため、
## パスで読み、引き渡しの後に `warm_up()` が1コマに収まるぶんずつ読む(Architecture.md 4.0.6節)。
const CARD_MATCH_SCREEN_SCRIPT := "res://scripts/ui/card_match_screen.gd"
const LOAD_ORDER := preload("res://scripts/boot/script_load_order.gd")
## 対局画面まわりを読むのに1コマで使う時間。超えたら次のコマへ回す(`Boot` と同じ)。
const WARM_COMPILE_BUDGET_MSEC := 12
## ホームをタイトルの裏で描かせておくコマ数(初回の描画でテクスチャ・シェーダーの準備が走るため)。
const WARM_DRAW_FRAMES := 2
const WARM_REDRAWS := 2
## 他の画面にいる間に相手が見つかったとき、帯で知らせてから対局へ移るまでの間(GameDesign.md 11章)。
const FOUND_NOTICE_SECONDS := RankedWaitBanner.FOUND_NOTICE_SECONDS
const WAIT_BLOCKED_TEXT := "ランクマッチの待機をやめてから遊べます"

## 対局画面(`CardMatchScreen`)。`_match_screen()` が初めて呼ばれたときに作る。
var card_match_screen: Control
var rule_screen: RuleScreen:
	get:
		if _rule_screen == null:
			_rule_screen = _add_screen(RuleScreen.new())
			_rule_screen.back_pressed.connect(_show_home_back)
		return _rule_screen
var screen_guide_screen: ScreenGuideScreen:
	get:
		if _screen_guide_screen == null:
			_screen_guide_screen = _add_screen(ScreenGuideScreen.new())
			_screen_guide_screen.back_pressed.connect(_show_home_back)
		return _screen_guide_screen
var keyword_dict_screen: KeywordDictScreen:
	get:
		if _keyword_dict_screen == null:
			_keyword_dict_screen = _add_screen(KeywordDictScreen.new())
			_keyword_dict_screen.back_pressed.connect(_show_home_back)
		return _keyword_dict_screen
## v5.0のデッキ編集画面。
var card_deck_editor_screen: CardDeckEditorScreen:
	get:
		if _card_deck_editor_screen == null:
			_card_deck_editor_screen = _add_screen(CardDeckEditorScreen.new())
			_card_deck_editor_screen.back_pressed.connect(_on_deck_editor_closed)
			_card_deck_editor_screen.shop_requested.connect(_on_editor_shop_requested)
		return _card_deck_editor_screen
## デッキ一覧。管理と、対局前のデッキ選択の両方をこの1画面が兼ねる。
var card_deck_list_screen: CardDeckListScreen:
	get:
		if _card_deck_list_screen == null:
			_card_deck_list_screen = _add_screen(CardDeckListScreen.new())
			_card_deck_list_screen.back_pressed.connect(_on_deck_list_back)
			_card_deck_list_screen.create_requested.connect(_on_deck_create_requested)
			_card_deck_list_screen.edit_requested.connect(_on_deck_edit_requested)
			_card_deck_list_screen.deck_picked.connect(_on_deck_picked)
		return _card_deck_list_screen
## v5.0のカード一覧画面(砂時計図鑑)。
var card_list_screen: CardListScreen:
	get:
		if _card_list_screen == null:
			_card_list_screen = _add_screen(CardListScreen.new())
			_card_list_screen.back_pressed.connect(_show_home_back)
		return _card_list_screen
## 戦績。アカウント画面から開き、戻る先もアカウント画面(GameDesign.md 9章・19章)。
var stats_screen: CardStatsScreen:
	get:
		if _stats_screen == null:
			_stats_screen = _add_screen(CardStatsScreen.new())
			_stats_screen.back_pressed.connect(func() -> void: _show_only(account_screen, true))
		return _stats_screen
## リーサルパズルの一覧。戻るときに今日の1問の結果をホームの札へ映す(GameDesign.md 24章)。
var puzzle_picker_screen: CardPuzzlePickerScreen:
	get:
		if _puzzle_picker_screen == null:
			_puzzle_picker_screen = _add_screen(CardPuzzlePickerScreen.new())
			_puzzle_picker_screen.back_pressed.connect(_show_home_refreshing_battle)
			_puzzle_picker_screen.stage_selected.connect(_on_puzzle_stage_selected)
			_puzzle_picker_screen.endless_selected.connect(_on_puzzle_endless_selected)
		return _puzzle_picker_screen
## ソロモードのステージ一覧(GameDesign.md 27章)。戻るときに遠征の進み具合をホームの札へ映す。
var solo_map_screen: CardSoloMapScreen:
	get:
		if _solo_map_screen == null:
			_solo_map_screen = _add_screen(CardSoloMapScreen.new())
			_solo_map_screen.back_pressed.connect(_show_home_refreshing_battle)
			_solo_map_screen.battle_requested.connect(_on_solo_battle_requested)
		return _solo_map_screen
## ショップ(GameDesign.md 21章)。買ったものはホームのヘッダー(残高・アイコン)へすぐ効かせる。
var shop_screen: CardShopScreen:
	get:
		if _shop_screen == null:
			_shop_screen = _add_screen(CardShopScreen.new())
			_shop_screen.back_pressed.connect(_on_shop_back)
			_shop_screen.purchased.connect(func() -> void: home_screen.refresh_account())
		return _shop_screen
## ルームマッチの専用画面(GameDesign.md 11章)。
var card_room_screen: CardRoomScreen:
	get:
		if _card_room_screen == null:
			_card_room_screen = _add_screen(CardRoomScreen.new())
			_card_room_screen.back_pressed.connect(_show_home_back)
			_card_room_screen.deck_change_requested.connect(_on_room_deck_change_requested)
			_card_room_screen.matched.connect(_on_room_match_found)
		return _card_room_screen
## ランクマッチの専用画面(GameDesign.md 28章)。待機の帯・待っている間のCPU戦とつながるため最初から作る。
var card_ranked_match_screen: CardRankedMatchScreen
## ランクマッチの段位・ランキング一覧(同章)。
var card_rank_screen: CardRankScreen:
	get:
		if _card_rank_screen == null:
			_card_rank_screen = _add_screen(CardRankScreen.new())
			_card_rank_screen.back_pressed.connect(_show_home_back)
		return _card_rank_screen
## CPU戦の思考レベル選択モーダル(GameDesign.md 13章)。対局へ入る前の確認なので、画面と待機の帯より手前に置く。
var card_cpu_difficulty_picker: CardCpuDifficultyPicker:
	get:
		if _card_cpu_difficulty_picker == null:
			_card_cpu_difficulty_picker = CardCpuDifficultyPicker.new()
			add_child(_card_cpu_difficulty_picker)
			move_child(_card_cpu_difficulty_picker, wait_banner.get_index() + 1)
			_card_cpu_difficulty_picker.picked.connect(_start_cpu_match)
		return _card_cpu_difficulty_picker
## 待っている間のCPU戦(GameDesign.md 11章)。
var waiting_cpu: WaitingCpuMatch
## ランクマッチを待機したまま他の画面にいる間の帯(同章)。
var wait_banner: RankedWaitBanner

## 初めて触れたときに作る画面の実体(上の各プロパティ)。作ったかどうかを見るときはこちらを読む。
var _rule_screen: RuleScreen
var _screen_guide_screen: ScreenGuideScreen
var _keyword_dict_screen: KeywordDictScreen
var _card_deck_editor_screen: CardDeckEditorScreen
var _card_deck_list_screen: CardDeckListScreen
var _card_list_screen: CardListScreen
var _stats_screen: CardStatsScreen
var _puzzle_picker_screen: CardPuzzlePickerScreen
var _solo_map_screen: CardSoloMapScreen
var _shop_screen: CardShopScreen
var _card_room_screen: CardRoomScreen
var _card_rank_screen: CardRankScreen
var _card_cpu_difficulty_picker: CardCpuDifficultyPicker
## `warm_up()` が読んだ対局画面まわりのスクリプト(キャッシュから消えないよう持つ)。
var _match_screen_scripts: Array[Resource] = []
var _match_return_screen: Control
## デッキ選択画面で確定するまで待たせている対局の導線(ランダム/CPU)。
var _pending_battle := Callable()
## デッキ選択を終えた(または取りやめた)ときの戻り先。ルームマッチの専用画面は
## デッキを選び直した後もそこへ戻るため、ホーム固定にできない。
var _deck_pick_return: Control
## アカウント画面を閉じたときの戻り先。タイトルから開いた場合だけタイトルへ戻す。
var _account_return_to_title := false
## ショップをデッキ編集の導線から開いた。戻るとデッキ編集へ帰す。
var _shop_from_editor := false

var _screens: Array[Control] = []
var _warm := Warm.COLD
## タイトルからホームへ移るときだけ使う砂のトランジション(GameDesign.md 9章)。
## 他の画面遷移はクロスフェード(_show_only)のまま変えていない。
var _sand_transition: SandTransition
var _active_screen: Control = null
var _fade_tween: Tween
## 遷移中は全画面の入力を塞ぐ透明ブロッカー。連打による二重遷移や、
## フェード中に背後の画面がクリックされることを防ぐ。
var _transition_blocker: ColorRect

## タイトルは起動シーン(`Boot`)が先に出したものを `adopt_title()` で受け取る(Architecture.md 4.0.6節)。
@onready var title_screen: TitleScreen = get_node_or_null(TITLE_NODE)
@onready var home_screen: HomeScreen = $HomeScreen
@onready var account_screen: AccountScreen = $AccountScreen


func _ready() -> void:
	ButtonFeel.watch_tree(get_tree())
	# 起動シーンを経ずに生成された(テストなど)ときは自分でタイトルを作る。
	if title_screen == null:
		adopt_title((load(TITLE_SCENE) as PackedScene).instantiate())
		title_screen = get_node(TITLE_NODE)
	_screens = [
		title_screen,
		home_screen,
		account_screen,
	]
	# コードで組む画面の多くは、初めて触れたときに作る(下の各プロパティ。Architecture.md 4.0.6節)。
	card_ranked_match_screen = CardRankedMatchScreen.new()
	card_ranked_match_screen.set_anchors_preset(Control.PRESET_FULL_RECT)
	card_ranked_match_screen.visible = false
	add_child(card_ranked_match_screen)
	card_ranked_match_screen.back_pressed.connect(func() -> void: _show_only(home_screen, true))
	card_ranked_match_screen.matched.connect(_on_ranked_match_found)
	card_ranked_match_screen.browse_requested.connect(func() -> void: _show_only(home_screen, true))
	card_ranked_match_screen.waiting_ended.connect(_on_ranked_waiting_ended)
	_screens.append(card_ranked_match_screen)
	# 帯は画面の上に重ね、モーダルよりは奥に置く。
	wait_banner = RankedWaitBanner.new()
	add_child(wait_banner)
	wait_banner.open_pressed.connect(func() -> void: _show_only(card_ranked_match_screen))
	wait_banner.cancel_pressed.connect(card_ranked_match_screen.cancel_waiting)
	# 相手が来た知らせは対局画面の上に重ねるため、同じく対局画面より手前に置く。
	var waiting_prompt := WaitingCpuPrompt.new()
	add_child(waiting_prompt)
	waiting_cpu = WaitingCpuMatch.new(waiting_prompt)
	add_child(waiting_cpu)
	waiting_cpu.match_chosen.connect(_on_waiting_cpu_match_chosen)
	card_ranked_match_screen.cpu_requested.connect(
		_on_waiting_cpu_requested.bind(card_ranked_match_screen)
	)
	_transition_blocker = _make_transition_blocker()
	add_child(_transition_blocker)
	_sand_transition = SandTransition.new()
	add_child(_sand_transition)
	title_screen.start_requested.connect(_on_title_start_requested)
	# アカウント画面はタイトルとホームの両方から開く(GameDesign.md 14章)。
	# 戻り先が異なるため、どちらから来たかを_account_return_screenに覚えておく
	title_screen.account_requested.connect(_on_account_requested.bind(true))
	home_screen.account_requested.connect(_on_account_requested.bind(false))
	account_screen.back_pressed.connect(_on_account_back)
	account_screen.stats_requested.connect(_on_stats_requested)
	account_screen.profile_changed.connect(func() -> void: home_screen.refresh_account())
	# 対局画面から戻る先は各導線が設定するが、設定される前に戻る操作が起きても
	# 落ちないよう既定をホームにしておく
	_match_return_screen = home_screen
	home_screen.online_resume_requested.connect(
		func(record: Dictionary) -> void:
			if not _blocked_by_ranked_wait():
				_on_online_resume_requested(record)
	)
	home_screen.rank_requested.connect(_on_rank_screen_requested)
	home_screen.puzzle_requested.connect(_unless_ranked_wait.bind(_on_puzzle_requested))
	home_screen.solo_requested.connect(_unless_ranked_wait.bind(_on_solo_requested))
	home_screen.weekly_solo_requested.connect(_unless_ranked_wait.bind(_on_weekly_solo_requested))
	home_screen.deck_list_requested.connect(_on_deck_list_requested)
	home_screen.hourglass_list_requested.connect(_on_hourglass_list_requested)
	home_screen.spotlight_requested.connect(_on_spotlight_requested)
	home_screen.shop_requested.connect(_on_shop_requested)
	home_screen.tutorial_requested.connect(_unless_ranked_wait.bind(_on_tutorial_requested))
	home_screen.rules_requested.connect(_on_rules_requested)
	home_screen.screen_guide_requested.connect(_on_screen_guide_requested)
	home_screen.keyword_dict_requested.connect(func() -> void: _show_only(keyword_dict_screen))
	home_screen.cpu_match_requested.connect(_unless_ranked_wait.bind(_on_cpu_match_deck_requested))
	home_screen.ranked_match_deck_requested.connect(_on_ranked_match_deck_requested)
	home_screen.room_match_requested.connect(_unless_ranked_wait.bind(_on_room_match_requested))
	NetSession.ensure_ready(self)
	# 攻略サイトから開いた再生は来訪として数えない(GameDesign.md 22章の通過数は遊びに来た人のため)。
	if not ReplayLaunch.requested():
		FunnelService.on_launch()
	HourglassLive.ensure_ready(self)
	SoundBank.ensure_ready(self)
	SoundBank.wire_tree(self)
	MusicPlayer.ensure_ready(self)
	get_tree().root.size_changed.connect(_on_window_resized)
	_on_window_resized()
	_show_only(title_screen)


## 縦横が変わったときだけ基準解像度を差し替え、全画面を並べ直させる(Architecture.md 4.7節)。
## 表示していない画面にも呼ぶ(出した瞬間に古い配置が映らないように)。
func _on_window_resized() -> void:
	if not ScreenOrientation.update(get_tree().root.size):
		return
	var portrait := ScreenOrientation.is_portrait()
	get_tree().root.content_scale_size = ScreenOrientation.base_size()
	for screen in _screens:
		if screen.has_method("apply_orientation"):
			screen.call("apply_orientation", portrait)
	wait_banner.apply_orientation(portrait)


## ブラウザは最初のユーザー操作より前の音声再生を許さないため、最初の入力をここで拾って
## BGMの再生開始を許可する。1度きりでよいので、通知したら以降は入力を見ない。
func _input(event: InputEvent) -> void:
	if not (
		event is InputEventMouseButton or event is InputEventScreenTouch or event is InputEventKey
	):
		return
	note_user_gesture()


## 起動シーン(`Boot`)はタイトルを `Main` より先に出す。木へ入る前に呼び、`main.tscn` で
## タイトルがあった位置(ホームの直後)へ置く。遷移の重なり順を変えないため。
func adopt_title(title: TitleScreen) -> void:
	title.name = TITLE_NODE
	add_child(title)
	move_child(title, get_node("HomeScreen").get_index() + 1)


## 最初の操作を受けた。BGMの再生を許し、以降は入力を見ない。
func note_user_gesture() -> void:
	MusicPlayer.notify_user_gesture()
	set_process_input(false)


## Escで戻れるようにする(GameDesign.md 9章)。いまの画面の `back_pressed` へ
## 委譲するだけで、戻る先の判断はそれぞれの `back_pressed` ハンドラのまま変えない。
## 対局画面(`CardMatchScreen`)は対象選択の取り消しに自前でEscを使っているため、
## 対局中(`is_interactive()`)はここから発動させない。
func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed("ui_cancel"):
		return
	if _active_screen == null or not _active_screen.has_signal("back_pressed"):
		return
	if _active_screen == card_match_screen and card_match_screen.is_interactive():
		return
	get_viewport().set_input_as_handled()
	_active_screen.emit_signal("back_pressed")


## タイトル画面を押されたときの遷移。ロゴの演出 → 砂が画面を覆う → 画面を差し替える →
## 砂が下へ抜ける、の順で進める。砂が覆いきっている間に差し替えるため、
## 通常のクロスフェード(_show_only)は砂の下で起きて見えない。
## ホームを一度も開いていない人は、ホームを経ずに誘導対局へ直行する(GameDesign.md 18章)。
func _on_title_start_requested() -> void:
	var first_visit := not UiState.has_seen_home()
	if first_visit:
		FunnelService.reach(FunnelService.TUTORIAL_START)
		UiState.mark_first_play_date(DailyMissionService.today())
	await title_screen.play_launch()
	await _sand_transition.cover()
	await warm_up()
	if first_visit:
		_match_screen().start_tutorial_match()
		_match_return_screen = home_screen
		_show_only(_match_screen())
	else:
		_show_only(home_screen)
	await _sand_transition.reveal()


## タイトルを押した後に止まらないよう、対局画面の生成・場の砂時計のガラスのコンパイル・ホームの初回描画をタイトルの裏で先に済ませる。
## `Boot` が引き渡した直後に呼ぶ。済む前に押されたときは、砂が覆いきった時点で終わりを待つ。
func warm_up() -> void:
	if _warm == Warm.WARM:
		return
	if _warm == Warm.WARMING:
		await warmed
		return
	_warm = Warm.WARMING
	await _compile_match_scripts()
	_match_screen()
	# 場の砂時計のガラスは初回のコンパイルが重い(Web版で1種あたり0.5秒超。スマホではさらに重い)。対局の最中に止めないよう、ここで全種を済ませる。
	await HourglassLive.warm_glass()
	# 不透明なタイトルが前にあるため、ホームを出しても映らない。止めたまま描かせるだけ。
	var home_was_visible := home_screen.visible
	home_screen.visible = true
	for i in WARM_DRAW_FRAMES:
		await get_tree().process_frame
	if _active_screen != home_screen:
		home_screen.visible = home_was_visible
	# カードを並べる重い画面は、初めて開いたコマで札の飾り・文字を一度に描いて止まる。ここで2回描いておき、
	# 形の控え(`ShapeCache` は2回目に控える)と文字の下ごしらえを済ませる。
	# 画面を作る(初めて触れたとき)・開く・描くは、それぞれ別のコマに分ける。
	var editor := card_deck_editor_screen
	await get_tree().process_frame
	editor.open(-1)
	await _draw_behind_title(editor)
	var almanac := card_list_screen
	await get_tree().process_frame
	almanac.open()
	await _draw_behind_title(almanac)
	_warm = Warm.WARM
	warmed.emit()


## 対局画面まわりのスクリプトを、参照される側から1コマ `WARM_COMPILE_BUDGET_MSEC` ずつ読む。
## 部品は `CardMatchScreen` を型で持たないため、1本ずつ別のコマでコンパイルできる。
func _compile_match_scripts() -> void:
	var paths: Array[String] = LOAD_ORDER.MATCH_PATHS
	# 読んだものを持っておく(誰も参照していないスクリプトは手放すとキャッシュから消える)。
	var loaded: Array[Resource] = []
	var next := 0
	while next < paths.size():
		var started := Time.get_ticks_msec()
		while next < paths.size() and Time.get_ticks_msec() - started < WARM_COMPILE_BUDGET_MSEC:
			loaded.append(load(paths[next]))
			next += 1
		await get_tree().process_frame
	_match_screen_scripts = loaded


## 不透明なタイトルの裏で画面を `WARM_REDRAWS` 回描かせる(映らない)。
func _draw_behind_title(screen: Control) -> void:
	var was_visible := screen.visible
	screen.visible = true
	for i in WARM_REDRAWS:
		_redraw_tree(screen)
		# 描いたコマを越えるまで待つ(ヘッドレスでは `frame_post_draw` が来ないため process_frame で数える)。
		await get_tree().process_frame
		await get_tree().process_frame
	if _active_screen != screen:
		screen.visible = was_visible


func _redraw_tree(node: Node) -> void:
	if node is CanvasItem:
		(node as CanvasItem).queue_redraw()
	for child in node.get_children():
		_redraw_tree(child)


func _on_match_back() -> void:
	# パズル・ソロモードから戻ったときは、クリアの印を付け直すために一覧を組み直す。
	if _match_return_screen != null and _match_return_screen == _puzzle_picker_screen:
		puzzle_picker_screen.open()
	elif _match_return_screen != null and _match_return_screen == _solo_map_screen:
		solo_map_screen.open()
	_show_only(_match_return_screen, true)
	home_screen.refresh_account()
	# 対局は待機状態(ボタンの無効化)を残したまま始まるため、戻った時点で解く。
	home_screen.reset_battle_tab()
	if _card_room_screen != null:
		_card_room_screen.reset_after_match()
	# 待っている間のCPU戦から戻ったときだけ、キューを残して待機を続ける(GameDesign.md 11章)。
	if waiting_cpu.finish() == card_ranked_match_screen:
		card_ranked_match_screen.resume_waiting()
	else:
		card_ranked_match_screen.reset_after_match()


## 対戦結果画面からランクマッチへ戻る。結果パネルを閉じるだけでなく、
## 対局画面の状態・通信を片付けてから待機画面を開く。
func _on_matchmaking_requested() -> void:
	_match_screen().abandon_match()
	card_ranked_match_screen.reset_after_match()
	_match_return_screen = home_screen
	_show_only(card_ranked_match_screen)
	card_ranked_match_screen.begin_match()


## 誘導対局の結果パネルの「遠征へ」(GameDesign.md 18章)。ホームを経ずに遠征の出発へ進む。
## ホームを開いた扱いにして、ここで閉じても次の起動で誘導対局へ戻さない。
func _on_tutorial_expedition_requested() -> void:
	_match_screen().abandon_match()
	UiState.mark_home_seen()
	home_screen.reset_battle_tab()
	_match_return_screen = home_screen
	solo_map_screen.open_in(false)
	_show_only(solo_map_screen)


## 初めてのCPU戦の敗北の結果パネルから、ルール画面へ(GameDesign.md 9章)。戻る先はホーム。
func _on_match_rules_requested() -> void:
	_match_screen().abandon_match()
	_match_return_screen = home_screen
	home_screen.reset_battle_tab()
	if waiting_cpu.finish() == card_ranked_match_screen:
		card_ranked_match_screen.resume_waiting()
	else:
		card_ranked_match_screen.reset_after_match()
	_on_rules_requested()


func _on_account_requested(from_title: bool) -> void:
	_account_return_to_title = from_title
	_show_only(account_screen)
	account_screen.refresh()


func _on_account_back() -> void:
	_show_only(title_screen if _account_return_to_title else home_screen, true)
	home_screen.refresh_account()


## CPU戦。先手/後手・相手のデッキなどはCPU戦の設定(GameDesign.md 13章)で決まる。
func _start_cpu_match(settings: CpuMatchSettings) -> void:
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var deck := settings.pick_foe_deck(rng)
	_match_screen().start_cpu_match(
		CardDeckSave.selected_deck(), deck["cards"], -1, false, null, deck["name"], settings
	)
	_match_return_screen = home_screen
	_show_only(_match_screen())


## 対局を始める前に、保存済みデッキから使うものを選ばせる(GameDesign.md 9章)。
## **デッキを1つも保存していない場合は選択画面を挟まない**。その場合はプリセットの
## 「基本」で入る(GameDesign.md 18章)ため、選ぶ対象が存在しない。
func _request_battle(start: Callable) -> void:
	if CardDeckSave.list_decks().is_empty():
		start.call()
		return
	_pending_battle = start
	_deck_pick_return = home_screen
	card_deck_list_screen.open_pick()
	_show_only(card_deck_list_screen)


## 「対戦する」= ランクマッチ(GameDesign.md 11章・28章)。デッキ選択画面を終えたら
## ホームへは戻らず専用画面へ入り、その画面がキューへの参加まで行う。
func _on_ranked_match_deck_requested() -> void:
	if card_ranked_match_screen.is_waiting():
		_show_only(card_ranked_match_screen)
		return
	FunnelService.reach(FunnelService.ONLINE_TRY)
	_request_battle(func() -> void: _begin_ranked_match())


func _begin_ranked_match() -> void:
	_show_only(card_ranked_match_screen)
	card_ranked_match_screen.begin_match()


## ランクマッチの待機画面から、段位・ランキング一覧を開く。
func _on_rank_screen_requested() -> void:
	_show_only(card_rank_screen)
	card_rank_screen.open()


## ルームマッチは専用画面へ直行する。**共通のデッキ選択画面を先に挟まない**
## (GameDesign.md 9章)。デッキはその画面の中で選び直せる。
func _on_room_match_requested() -> void:
	FunnelService.reach(FunnelService.ONLINE_TRY)
	card_room_screen.open()
	_show_only(card_room_screen)


## ルームマッチ画面の「変更」。選び終わったらその画面へ戻す。
func _on_room_deck_change_requested() -> void:
	if CardDeckSave.list_decks().is_empty():
		return
	_pending_battle = func() -> void: card_room_screen.open()
	_deck_pick_return = card_room_screen
	card_deck_list_screen.open_pick()
	_show_only(card_deck_list_screen)


## デッキ選択の直後に思考レベルの選択(GameDesign.md 13章)を挟んでからCPU戦を始める。
## 詳細設定はそのモーダルの「詳細設定」から開く。
func _on_cpu_match_deck_requested() -> void:
	_request_battle(func() -> void: card_cpu_difficulty_picker.open())


## 待機画面の「待っている間CPUと対戦する」(GameDesign.md 11章)。CPUのデッキを読む間に
## キャンセル・マッチ成立で待機画面を離れていたら始めない。
func _on_waiting_cpu_requested(screen: Control) -> void:
	var deck: Dictionary = await WaitingCpuDeck.pick(NetSession.client)
	if _active_screen != screen or screen.queue == null:
		return
	waiting_cpu.begin(screen)
	_match_screen().start_cpu_match(
		screen.deck, deck["cards"], -1, false, null, CardCpuDecks.foe_name(deck)
	)
	_match_return_screen = screen
	_show_only(_match_screen())


## 知らせで「マッチングする」を選んだ。CPU戦を打ち切り、待機画面で通常の待機へ戻す。
func _on_waiting_cpu_match_chosen(screen: Control) -> void:
	_match_screen().abandon_match()
	_show_only(screen, true)
	screen.resume_waiting()


## デッキ選択画面で1つ選んだ。以後の初期値として覚えてから、待たせていた導線へ進む。
func _on_deck_picked(index: int) -> void:
	CardDeckSave.set_selected_index(index)
	var start := _pending_battle
	_pending_battle = Callable()
	var back_to: Control = _deck_pick_return if _deck_pick_return != null else home_screen
	_deck_pick_return = home_screen
	# オンラインは待機の文言をバトルタブへ出すため、先に戻り先の画面へ戻してから始める。
	_show_only(back_to)
	if start.is_valid():
		start.call()


## デッキ一覧の戻る。選ぶ途中で戻った場合は待たせていた導線を捨てる。
func _on_deck_list_back() -> void:
	_pending_battle = Callable()
	_show_only(_deck_pick_return if _deck_pick_return != null else home_screen, true)
	_deck_pick_return = home_screen


func _on_deck_create_requested() -> void:
	card_deck_editor_screen.open(-1)
	_show_only(card_deck_editor_screen)


## 選ぶ途中で不足のあるデッキを直しに行った場合は、待たせていた導線を捨てる(GameDesign.md 21章)。
func _on_deck_edit_requested(index: int) -> void:
	_pending_battle = Callable()
	_deck_pick_return = home_screen
	card_deck_editor_screen.open(index)
	_show_only(card_deck_editor_screen)


## 編集画面は一覧からしか開かないため、閉じたら一覧へ戻す。
func _on_deck_editor_closed() -> void:
	card_deck_list_screen.open_manage()
	_show_only(card_deck_list_screen, true)


## デッキタブの「デッキ編集」。保存済みのデッキを並べた一覧から入る。
func _on_deck_list_requested() -> void:
	card_deck_list_screen.open_manage()
	_show_only(card_deck_list_screen)


## ショップ(GameDesign.md 21章)。残高は購入で動くため、開くたびに読み直す。
func _on_shop_requested() -> void:
	_shop_from_editor = false
	shop_screen.open()
	_show_only(shop_screen)


## デッキ編集でロックされたカードを押した先(GameDesign.md 21章)。戻るとデッキ編集へ帰る。
func _on_editor_shop_requested(set_id: String) -> void:
	_shop_from_editor = true
	shop_screen.open(set_id)
	_show_only(shop_screen)


func _on_shop_back() -> void:
	home_screen.refresh_account()
	if _shop_from_editor:
		_shop_from_editor = false
		card_deck_editor_screen.refresh_ownership()
		_show_only(card_deck_editor_screen, true)
		return
	_show_only(home_screen, true)


## 砂時計一覧はカード一覧(CardListScreen)。所有状況はショップでの購入等で
## 画面の外から変わるため、開くたびに数え直す(`open()`)。
func _on_hourglass_list_requested() -> void:
	card_list_screen.open()
	_show_only(card_list_screen)


## ホームの「今日のカード」(GameDesign.md 9章)。図鑑をそのカードを選んだ状態で開く。
func _on_spotlight_requested(card: CardData) -> void:
	_on_hourglass_list_requested()
	card_list_screen.show_card(card)


## ルール(遊び方)。進捗は保存せず、開くたび先頭のページから始める。
## 誘導対局(GameDesign.md 18章)。通常のCPU戦と同じ画面へ入り、指示だけが重なる。
func _on_tutorial_requested() -> void:
	FunnelService.reach(FunnelService.TUTORIAL_START)
	_match_screen().start_tutorial_match()
	_match_return_screen = home_screen
	_show_only(_match_screen())


func _on_rules_requested() -> void:
	rule_screen.restart()
	_show_only(rule_screen)


## 画面の見かた(GameDesign.md 20章)。進捗は保存しないため、開くたび先頭へ戻す。
func _on_screen_guide_requested() -> void:
	screen_guide_screen.restart()
	_show_only(screen_guide_screen)


## ランクマッチ(GameDesign.md 28章)。配置フェーズが無いため、デッキと山札の種を交換したら
## そのまま対局へ入る。`is_ranked`を立てて段位を対局結果に反映させる。
## opponent_uid は相手の表示名(14章)に使う。
## 他の画面にいる間に見つかったら、帯で知らせてから移り、対局後はその画面へ戻す(11章)。
func _on_ranked_match_found(match_id: String, my_side: int, opponent_uid: String) -> void:
	waiting_cpu.finish()
	var return_screen: Control = home_screen
	if wait_banner.visible:
		wait_banner.show_found()
		await get_tree().create_timer(FOUND_NOTICE_SECONDS).timeout
		if _active_screen != card_ranked_match_screen:
			return_screen = _active_screen
	_match_screen().start_online_match(
		card_ranked_match_screen.deck,
		NetSession.client,
		match_id,
		my_side,
		false,
		opponent_uid,
		true,
		true
	)
	_match_return_screen = return_screen
	_show_only(_match_screen())


## ルームマッチ。持ち時間の入/切は部屋の設定であり、ここで対局画面まで運ぶ
## (GameDesign.md 5章)。戻り先はルームマッチ画面ではなくホームとする
## (対局が終わった時点でその部屋はもう無い)。
func _on_room_match_found(
	match_id: String, my_side: int, opponent_uid: String, time_limit: bool
) -> void:
	_match_screen().start_online_match(
		CardDeckSave.selected_deck(),
		NetSession.client,
		match_id,
		my_side,
		true,
		opponent_uid,
		time_limit
	)
	_match_return_screen = home_screen
	_show_only(_match_screen())


## リーサルパズル(GameDesign.md 24章)。一覧で選んだ1問を対局画面で解く。
func _on_puzzle_requested() -> void:
	puzzle_picker_screen.open()
	_show_only(puzzle_picker_screen)


func _on_puzzle_stage_selected(stage: PuzzleStageData) -> void:
	if DailyPuzzle.is_daily(stage):
		FunnelService.reach(FunnelService.DAILY_PUZZLE)
	_match_screen().puzzle.start(stage)
	_match_return_screen = puzzle_picker_screen
	_show_only(_match_screen())


## エンドレス(GameDesign.md 24章)。押すたびに同梱の問題集から1問を選ぶ。
func _on_puzzle_endless_selected() -> void:
	_match_screen().puzzle.start(EndlessPuzzles.next(), true)
	_match_return_screen = puzzle_picker_screen
	_show_only(_match_screen())


## ソロモード(GameDesign.md 27章)。一覧で選んだステージを種類ごとに振り分ける。
func _on_solo_requested() -> void:
	solo_map_screen.open_in(false)
	_show_only(solo_map_screen)


## 週替わりの遠征(GameDesign.md 27章「週替わりの遠征」)。
func _on_weekly_solo_requested() -> void:
	solo_map_screen.open_in(true)
	_show_only(solo_map_screen)


func _on_solo_battle_requested(run: SoloRun) -> void:
	_match_screen().solo.start(run)
	_match_return_screen = solo_map_screen
	_show_only(_match_screen())


func _on_stats_requested() -> void:
	stats_screen.open()
	_show_only(stats_screen)


## 切断した対局へ戻る(GameDesign.md 11章)。戻れなかった場合も画面はそのまま出し、
## 理由を1行で示す(対局画面側が文言を出す)。
func _on_online_resume_requested(record: Dictionary) -> void:
	_match_return_screen = home_screen
	_show_only(_match_screen())
	await _match_screen().resume_online_match(NetSession.client, record)
	home_screen.battle_tab.refresh()


## 対局画面から戻るときは、必ずポーリングを止めてから離れる(Architecture.md 6.1節)。
## 攻略サイトから開いた再生(GameDesign.md 32章)。タイトル・ホームを経ずに再生画面だけを出し、戻る先を持たない。
func start_launch_replay() -> void:
	_match_screen().start_replay(ReplayLaunch.record())
	_show_only(_match_screen())


func _on_card_match_back() -> void:
	if ReplayLaunch.requested():
		return
	await card_match_screen.stop_networking()
	_on_match_back()


## 待機中は対局画面を使う遊びへ入れない(GameDesign.md 11章)。帯へ知らせて真を返す。
func _blocked_by_ranked_wait() -> bool:
	if not card_ranked_match_screen.is_waiting():
		return false
	wait_banner.flash(WAIT_BLOCKED_TEXT)
	return true


func _unless_ranked_wait(action: Callable) -> void:
	if not _blocked_by_ranked_wait():
		action.call()


func _on_ranked_waiting_ended(message: String) -> void:
	wait_banner.show_ended(message)


## 帯は待機中、待機画面・対局画面・タイトル以外にいるときだけ出す。
func _refresh_wait_banner() -> void:
	var waiting := card_ranked_match_screen.is_waiting()
	var away := not [card_ranked_match_screen, card_match_screen, title_screen].has(_active_screen)
	if waiting and away and not wait_banner.visible:
		wait_banner.begin(card_ranked_match_screen.started_msec)
	wait_banner.set_shown(waiting and away)


## 対局画面を返す。無ければ作り、もとの位置(統計画面の直後)へ差し込む
## (後から足した子ほど手前に描かれ、モーダルや砂を覆ってしまうため)。
func _match_screen() -> Control:
	if card_match_screen != null:
		return card_match_screen
	card_match_screen = _add_screen((load(CARD_MATCH_SCREEN_SCRIPT) as GDScript).new())
	card_match_screen.connect("back_pressed", _on_card_match_back)
	card_match_screen.connect("matchmaking_pressed", _on_matchmaking_requested)
	card_match_screen.connect("expedition_pressed", _on_tutorial_expedition_requested)
	card_match_screen.connect("rules_pressed", _on_match_rules_requested)
	return card_match_screen


## 後から作った画面を、隠して止めたまま画面一覧へ加える。待機の帯・モーダル・砂より奥(帯の直前)へ
## 差し込む(後から足した子ほど手前に描かれるため)。
func _add_screen(screen: Control) -> Control:
	# アンカーは直接代入する。`set_anchors_preset()` は今の矩形を保つように offset を
	# 計算し直すため、生成直後(サイズ0)のノードへ使うと0のまま固定される。
	screen.anchor_right = 1.0
	screen.anchor_bottom = 1.0
	screen.visible = false
	_set_screen_running(screen, false)
	add_child(screen)
	move_child(screen, wait_banner.get_index())
	_screens.append(screen)
	if ScreenOrientation.is_portrait() and screen.has_method("apply_orientation"):
		screen.call("apply_orientation", true)
	return screen


func _show_home_back() -> void:
	_show_only(home_screen, true)


## ソロモードの一覧から戻る。今日の1問・遠征の進み具合を、ホームの「ソロモード」の札へ映す。
func _show_home_refreshing_battle() -> void:
	home_screen.refresh_battle_tab()
	_show_only(home_screen, true)


func _make_transition_blocker() -> ColorRect:
	var blocker := ColorRect.new()
	blocker.color = Color(0, 0, 0, 0)
	blocker.anchor_right = 1.0
	blocker.anchor_bottom = 1.0
	blocker.mouse_filter = Control.MOUSE_FILTER_STOP
	blocker.visible = false
	return blocker


## 表示中の画面を screen へクロスフェードで切り替える。連打などで遷移中に
## 別の遷移が始まっても破綻しないよう、進行中のTweenをkillしてから作り直す。
## going_back が真なら、フェードへ重ねる横移動の向きを戻る側にする
## (GameDesign.md 9章「次の画面がわずかに右から滑り込み、戻るときは左へ抜ける」)。
func _show_only(screen: Control, going_back: bool = false) -> void:
	if screen == _active_screen:
		return
	if _fade_tween != null and _fade_tween.is_valid():
		_fade_tween.kill()

	var previous := _active_screen
	_active_screen = screen
	# `HomeScreen._ready()` は表示されなくても起動時に走るため、印は実際に出した時点で立てる。
	# 通過数の「ホーム」も同じ時点で数える(誘導対局を終えて初めてホームへ来た人を含めるため)。
	if screen == home_screen:
		var first_home := not UiState.has_seen_home()
		UiState.mark_home_seen()
		FunnelService.reach(FunnelService.HOME)
		home_screen.offer_welcome_days()
		# 誘導対局を飛ばして初めてホームへ来た人にだけ、すなえるが練習の入口を示す(GameDesign.md 18章)。
		if first_home and not UiState.has_done_tutorial():
			home_screen.offer_sunaeru_hint()

	for s in _screens:
		if s != previous and s != screen:
			s.visible = false
			s.modulate.a = 1.0
			_set_screen_running(s, false)

	_set_screen_running(screen, true)
	if not screen.visible:
		screen.modulate.a = 0.0
	screen.visible = true
	_transition_blocker.visible = true

	_fade_tween = create_tween()
	_fade_tween.set_parallel(true)
	_fade_tween.tween_property(screen, "modulate:a", 1.0, SCREEN_FADE_DURATION)
	if previous != null:
		_fade_tween.tween_property(previous, "modulate:a", 0.0, SCREEN_FADE_DURATION)
	ScreenTransitionFx.apply(_fade_tween, screen, previous, going_back, SCREEN_FADE_DURATION)
	_fade_tween.finished.connect(_on_transition_finished.bind(screen, previous))

	# BGMの切り替えは画面遷移のハブであるここ1箇所で行い、画面ごとに書き散らさない
	# (Architecture.md 9章)。対局が終わって結果パネルが出ている間は対局画面が止める。
	MusicPlayer.play(_track_for(screen))
	_refresh_wait_banner()


## 画面はすべて木に残したまま出し入れするため、隠した画面は丸ごと止める。止めないと見えない画面の
## `_process`・Tween・入力の処理が毎フレーム走り続ける(Architecture.md 4.0節)。
func _set_screen_running(screen: Control, running: bool) -> void:
	screen.process_mode = Node.PROCESS_MODE_INHERIT if running else Node.PROCESS_MODE_DISABLED


## 画面ごとのBGM。対局だけ専用曲、タイトルだけ専用曲、それ以外はホーム曲。
func _track_for(screen: Control) -> MusicPlayer.Track:
	if screen == card_match_screen:
		return MusicPlayer.Track.MATCH
	if screen == title_screen:
		return MusicPlayer.Track.TITLE
	return MusicPlayer.Track.HOME


func _on_transition_finished(screen: Control, previous: Control) -> void:
	screen.modulate.a = 1.0
	if previous != null and previous != screen:
		previous.visible = false
		previous.modulate.a = 1.0
		_set_screen_running(previous, false)
	ScreenTransitionFx.reset(screen, previous)
	_transition_blocker.visible = false
	_fade_tween = null
