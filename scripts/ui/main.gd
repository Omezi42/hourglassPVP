class_name Main
extends Control

## 押されてから止まらないための重い初回処理を、タイトルの裏で済ませ終えた(`warm_up()`)。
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
## 待たせているあいだの表示の、終わるまでの上限。
const WARM_RATIO_MAX := 0.99
## 他の画面にいる間に相手が見つかったとき、帯で知らせてから対局へ移るまでの間(GameDesign.md 11章)。
const FOUND_NOTICE_SECONDS := RankedWaitBanner.FOUND_NOTICE_SECONDS
const WAIT_BLOCKED_TEXT := "ランクマッチの待機をやめてから遊べます"

## 対局画面(`CardMatchScreen`)。`_match_screen()` が初めて呼ばれたときに作る。
var card_match_screen: Control
var rule_screen: RuleScreen:
	get:
		if _rule_screen == null:
			_rule_screen = _add_screen(RuleScreen.new())
			_rule_screen.back_pressed.connect(_step_back)
			_rule_screen.guide_requested.connect(
				func() -> void: _step_into(screen_guide_screen, screen_guide_screen.open)
			)
			_rule_screen.words_requested.connect(
				func() -> void: _step_into(keyword_dict_screen, keyword_dict_screen.open)
			)
		return _rule_screen
var screen_guide_screen: ScreenGuideScreen:
	get:
		if _screen_guide_screen == null:
			_screen_guide_screen = _add_screen(ScreenGuideScreen.new())
			_screen_guide_screen.back_pressed.connect(_step_back)
			_screen_guide_screen.rules_requested.connect(
				func() -> void: _step_into(rule_screen, rule_screen.open)
			)
		return _screen_guide_screen
var keyword_dict_screen: KeywordDictScreen:
	get:
		if _keyword_dict_screen == null:
			_keyword_dict_screen = _add_screen(KeywordDictScreen.new())
			_keyword_dict_screen.back_pressed.connect(_step_back)
			_keyword_dict_screen.card_requested.connect(
				func(card: CardData) -> void:
					_step_into(card_list_screen, card_list_screen.open)
					card_list_screen.show_card(card)
			)
		return _keyword_dict_screen
## 対局の種類を選ぶ画面(GameDesign.md 9章)。
var battle_choice: ChoiceScreen:
	get:
		if _battle_choice == null:
			_battle_choice = _add_screen(ChoiceScreen.new(ChoiceScreen.Kind.BATTLE))
			_battle_choice.back_pressed.connect(_show_home_back)
			_battle_choice.ranked_requested.connect(_on_ranked_match_deck_requested)
			_battle_choice.room_requested.connect(
				_unless_ranked_wait.bind(_on_room_match_requested)
			)
			_battle_choice.cpu_requested.connect(
				_unless_ranked_wait.bind(_on_cpu_match_deck_requested)
			)
			_battle_choice.rank_requested.connect(_on_rank_screen_requested)
		return _battle_choice
## ソロモードを選ぶ画面(同章)。
var solo_choice: ChoiceScreen:
	get:
		if _solo_choice == null:
			_solo_choice = _add_screen(ChoiceScreen.new(ChoiceScreen.Kind.SOLO))
			_solo_choice.back_pressed.connect(_show_home_back)
			_solo_choice.gate_requested.connect(_unless_ranked_wait.bind(_on_gate_requested))
			_solo_choice.weekly_requested.connect(_unless_ranked_wait.bind(_on_weekly_requested))
			_solo_choice.puzzle_requested.connect(_unless_ranked_wait.bind(_on_puzzle_requested))
			_solo_choice.cpu_requested.connect(
				_unless_ranked_wait.bind(_on_cpu_match_deck_requested)
			)
		return _solo_choice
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
			_card_list_screen.back_pressed.connect(_step_back)
		return _card_list_screen
## アカウント画面。タイトルとホームの両方から開く(GameDesign.md 14章)。
var account_screen: AccountScreen:
	get:
		if _account_screen == null:
			_account_screen = _add_screen(AccountScreen.new())
			_account_screen.back_pressed.connect(_on_account_back)
			_account_screen.stats_requested.connect(_on_stats_requested)
			_account_screen.profile_changed.connect(func() -> void: home_screen.refresh_account())
		return _account_screen
## 戦績。アカウント画面から開き、戻る先もアカウント画面(GameDesign.md 9章・19章)。
var stats_screen: CardStatsScreen:
	get:
		if _stats_screen == null:
			_stats_screen = _add_screen(CardStatsScreen.new())
			_stats_screen.back_pressed.connect(func() -> void: _show_only(account_screen, true))
		return _stats_screen
## リーサルパズルの一覧(GameDesign.md 24章)。
var puzzle_picker_screen: CardPuzzlePickerScreen:
	get:
		if _puzzle_picker_screen == null:
			_puzzle_picker_screen = _add_screen(CardPuzzlePickerScreen.new())
			_puzzle_picker_screen.back_pressed.connect(_show_hub_back)
			_puzzle_picker_screen.stage_selected.connect(_on_puzzle_stage_selected)
			_puzzle_picker_screen.endless_selected.connect(_on_puzzle_endless_selected)
		return _puzzle_picker_screen
## 関門と今週の主(GameDesign.md 27章)。
var solo_flow := SoloFlow.new(self)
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
			_card_room_screen.back_pressed.connect(_show_hub_back)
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
			_card_rank_screen.back_pressed.connect(_show_hub_back)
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
var _battle_choice: ChoiceScreen
var _solo_choice: ChoiceScreen
var _rule_screen: RuleScreen
var _screen_guide_screen: ScreenGuideScreen
var _keyword_dict_screen: KeywordDictScreen
var _card_deck_editor_screen: CardDeckEditorScreen
var _card_deck_list_screen: CardDeckListScreen
var _card_list_screen: CardListScreen
var _account_screen: AccountScreen
var _stats_screen: CardStatsScreen
var _puzzle_picker_screen: CardPuzzlePickerScreen
var _shop_screen: CardShopScreen
var _card_room_screen: CardRoomScreen
var _card_rank_screen: CardRankScreen
var _card_cpu_difficulty_picker: CardCpuDifficultyPicker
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
var _backstage := Backstage.new()
## 押されて待たせている。
var _start_waiting := false
## 最後に出した入口の画面(ホームか、選ぶ画面)。そこから入った先の「戻る」が帰る場所。
var _hub: SandScreen
## 遊び方・画面の見かた・辞書・図鑑の間を渡ってきた道(古い順)。
var _trail: Array[Control] = []
## 読めた今日のカードの絵のキー。地形の画面を出しているとき(か、次に出すとき)に色へ効かせる。
var _new_day := ""
var _active_screen: Control = null
var _fade_tween: Tween
## 遷移中は全画面の入力を塞ぐ透明ブロッカー。連打による二重遷移や、
## フェード中に背後の画面がクリックされることを防ぐ。
## 地形の画面どうしの移り変わりでは塞がない(次の画面は最初から押せる)。
var _transition_blocker: ColorRect

## タイトルは起動シーン(`Boot`)が先に出したものを `adopt_title()` で受け取る(Architecture.md 4.0.6節)。
@onready var title_screen: TitleScreen = get_node_or_null(TITLE_NODE)
@onready var home_screen: HomeScreen = $HomeScreen


func _ready() -> void:
	add_child(_backstage)
	_backstage.progressed.connect(_show_warm_ratio)
	ButtonFeel.watch_tree(get_tree())
	# 起動シーンを経ずに生成された(テストなど)ときは自分でタイトルを作る。
	if title_screen == null:
		adopt_title((load(TITLE_SCENE) as PackedScene).instantiate())
		title_screen = get_node(TITLE_NODE)
	_screens = [
		title_screen,
		home_screen,
	]
	# コードで組む画面の多くは、初めて触れたときに作る(下の各プロパティ。Architecture.md 4.0.6節)。
	card_ranked_match_screen = CardRankedMatchScreen.new()
	add_child(card_ranked_match_screen)
	card_ranked_match_screen.back_pressed.connect(_show_hub_back)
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
	title_screen.start_requested.connect(_on_title_start_requested)
	# アカウント画面は、どちらから来たかで戻り先が違う(`_account_return_to_title`)。
	title_screen.account_requested.connect(_on_account_requested.bind(true))
	home_screen.account_requested.connect(_on_account_requested.bind(false))
	# 対局画面から戻る先は各導線が設定するが、設定される前に戻る操作が起きても
	# 落ちないよう既定をホームにしておく
	_match_return_screen = home_screen
	_hub = home_screen
	home_screen.online_resume_requested.connect(
		func(record: Dictionary) -> void:
			if not _blocked_by_ranked_wait():
				_on_online_resume_requested(record)
	)
	home_screen.battle_requested.connect(func() -> void: _show_choice(battle_choice))
	home_screen.solo_requested.connect(func() -> void: _show_choice(solo_choice))
	home_screen.day_changed.connect(_on_day_changed)
	home_screen.deck_list_requested.connect(_on_deck_list_requested)
	home_screen.hourglass_list_requested.connect(_on_hourglass_list_requested)
	home_screen.spotlight_requested.connect(_on_spotlight_requested)
	home_screen.shop_requested.connect(_on_shop_requested)
	home_screen.tutorial_requested.connect(_unless_ranked_wait.bind(_on_tutorial_requested))
	home_screen.rules_requested.connect(_on_rules_requested)
	home_screen.screen_guide_requested.connect(_on_screen_guide_requested)
	home_screen.keyword_dict_requested.connect(
		func() -> void: _step_into(keyword_dict_screen, keyword_dict_screen.open)
	)
	NetSession.ensure_ready(self)
	home_screen.look_up_today()
	# 攻略サイトから開いた再生は来訪として数えない(GameDesign.md 22章の通過数は遊びに来た人のため)。
	if not ReplayLaunch.requested():
		FunnelService.on_launch()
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


## タイトルを押された。砂時計が返事をしてから、地形がホームの位置へ動く。
## ホームを一度も開いていない人は、ホームを経ずに誘導対局へ直行する(GameDesign.md 18章)。
func _on_title_start_requested() -> void:
	var first_visit := not UiState.has_seen_home()
	if first_visit:
		FunnelService.reach(FunnelService.TUTORIAL_START)
		UiState.mark_first_play_date(DailyMissionService.today())
	if _warm != Warm.WARM:
		_start_waiting = true
		_show_warm_ratio(_backstage.ratio)
		await warm_up()
		_start_waiting = false
		title_screen.show_loading(1.0)
	await title_screen.play_launch()
	if first_visit:
		_match_screen().start_tutorial_match()
		_match_return_screen = home_screen
		_show_only(_match_screen())
	else:
		_show_only(home_screen)


func _show_warm_ratio(ratio: float) -> void:
	if _start_waiting:
		title_screen.show_loading(minf(ratio, WARM_RATIO_MAX))


## タイトルを押した後に止まらないよう、対局画面の生成・場の砂時計のガラスのコンパイル・ホームの初回描画をタイトルの裏で先に済ませる。
## `Boot` が引き渡した直後に呼ぶ。済む前に押されたときは、読み込み中の表示のまま終わりを待つ。
func warm_up() -> void:
	if _warm == Warm.WARM:
		return
	if _warm == Warm.WARMING:
		await warmed
		return
	_warm = Warm.WARMING
	await _backstage.compile(LOAD_ORDER.MATCH_PATHS)
	_match_screen()
	# 器と札の面のシェーダーは初回のコンパイルが重い(Web版で合わせて1秒あまり)。対局の最中に止めないよう、ここで済ませる。
	await CardFaceArt.warm()
	await SandFigure.warm()
	# 不透明なタイトルが前にあるため、ホームを出しても映らない。止めたまま描かせるだけ。
	await _backstage.draw(home_screen, _is_active)
	# カードを並べる重い画面は、初めて開いたコマで札の飾り・文字を一度に描いて止まる。ここで2回描いておき、
	# 形の控え(`ShapeCache` は2回目に控える)と文字の下ごしらえを済ませる。
	# 画面を作る(初めて触れたとき)・開く・描くは、それぞれ別のコマに分ける。
	var editor := card_deck_editor_screen
	await get_tree().process_frame
	editor.open(-1)
	await _backstage.draw(editor, _is_active)
	var almanac := card_list_screen
	await get_tree().process_frame
	almanac.open()
	await _backstage.draw(almanac, _is_active)
	_warm = Warm.WARM
	warmed.emit()


func _is_active(screen: Control) -> bool:
	return _active_screen == screen


func _on_match_back() -> void:
	# パズルから戻ったときは、クリアの印を付け直すために一覧を組み直す。
	if _match_return_screen != null and _match_return_screen == _puzzle_picker_screen:
		puzzle_picker_screen.open()
	if not solo_flow.return_from_match(_match_return_screen):
		_show_only(_match_return_screen, true)
	home_screen.refresh_account()
	# 対局は待機状態(ボタンの無効化)を残したまま始まるため、戻った時点で解く。
	home_screen.reset_entries()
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


## 誘導対局の結果の「最初の関門へ」(GameDesign.md 18章)。ホームを経ずに関門の画面へ進む。
## ホームを開いた扱いにして、ここで閉じても次の起動で誘導対局へ戻さない。
func _on_tutorial_gate_requested() -> void:
	_match_screen().abandon_match()
	UiState.mark_home_seen()
	home_screen.reset_entries()
	_match_return_screen = home_screen
	solo_flow.show(solo_flow.gate_screen)


## 初めてのCPU戦の敗北の結果パネルから、ルール画面へ(GameDesign.md 9章)。戻る先はホーム。
func _on_match_rules_requested() -> void:
	_match_screen().abandon_match()
	_match_return_screen = home_screen
	home_screen.reset_entries()
	if waiting_cpu.finish() == card_ranked_match_screen:
		card_ranked_match_screen.resume_waiting()
	else:
		card_ranked_match_screen.reset_after_match()
	_on_rules_requested()


func _on_account_requested(from_title: bool) -> void:
	_account_return_to_title = from_title
	account_screen.open()
	_show_only(account_screen)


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
	_deck_pick_return = _hub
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
	if not CardDeckSave.list_decks().is_empty():
		pick_deck_for(card_room_screen, func() -> void: card_room_screen.open())


## `screen` で使うデッキを選び直す。選び終わったら `then` を呼び、選んでもやめても `screen` へ戻る。
func pick_deck_for(screen: Control, then: Callable) -> void:
	_pending_battle = then
	_deck_pick_return = screen
	card_deck_list_screen.open_pick(CardDeckListScreen.USE)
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
	# 思考レベルのモーダルなどは戻り先の画面に重ねるため、先に戻してから始める。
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
	card_deck_list_screen.open_manage(true)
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


## 誘導対局(GameDesign.md 18章)。通常のCPU戦と同じ画面へ入り、指示だけが重なる。
func _on_tutorial_requested() -> void:
	FunnelService.reach(FunnelService.TUTORIAL_START)
	_match_screen().start_tutorial_match()
	_match_return_screen = home_screen
	_show_only(_match_screen())


## ルール(遊び方)。進捗は保存せず、開くたび先頭のページから始める。
func _on_rules_requested() -> void:
	_trail.clear()
	rule_screen.open()
	_show_only(rule_screen)


## 画面の見かた(GameDesign.md 20章)。進捗は保存しないため、開くたび先頭へ戻す。
func _on_screen_guide_requested() -> void:
	screen_guide_screen.open()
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


func _on_gate_requested() -> void:
	solo_flow.show(solo_flow.gate_screen)


func _on_weekly_requested() -> void:
	solo_flow.show(solo_flow.weekly_screen)


func _on_stats_requested() -> void:
	stats_screen.open()
	_show_only(stats_screen)


## 切断した対局へ戻る(GameDesign.md 11章)。戻れなかった場合も画面はそのまま出し、
## 理由を1行で示す(対局画面側が文言を出す)。
func _on_online_resume_requested(record: Dictionary) -> void:
	_match_return_screen = home_screen
	_show_only(_match_screen())
	await _match_screen().resume_online_match(NetSession.client, record)
	home_screen.refresh_entries()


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
	card_match_screen.connect("gate_pressed", _on_tutorial_gate_requested)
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
	home_screen.refresh_entries()
	_show_only(home_screen, true)


## 入ってきた入口の画面へ戻る。ソロモードの進み具合・今日の1問の結果も、ここで読み直して映す。
## 遊び方・画面の見かた・辞書から、その先の画面へ渡る(GameDesign.md 16章)。通ってきた画面へ渡るときは、
## 新しく開かずにそこまで戻る(行き来を繰り返しても「戻る」が往復しないように)。
func _step_into(screen: Control, opener: Callable) -> void:
	var before := _trail.find(screen)
	if before >= 0:
		_trail.resize(before)
		_show_only(screen, true)
		return
	if _active_screen != _hub:
		_trail.append(_active_screen)
	opener.call()
	_show_only(screen)


## 渡ってきた画面の、開いていたページへ戻る。無ければホームへ。
func _step_back() -> void:
	if _trail.is_empty():
		_show_hub_back()
	else:
		_show_only(_trail.pop_back(), true)


func _show_hub_back() -> void:
	if _hub == home_screen:
		_show_home_back()
	else:
		_show_choice(_hub as ChoiceScreen, true)


func _show_choice(choice: ChoiceScreen, going_back := false) -> void:
	choice.open()
	_show_only(choice, going_back)
	choice.opened()


## 今日のカードが読めた。対局の途中で色が替わらないよう、地形の画面を出しているときだけ替える。
func _on_day_changed(art_key: String) -> void:
	_new_day = art_key
	var screen := _active_screen as SandScreen
	if screen != null:
		_take_new_day()
		screen.change_day()


func _take_new_day() -> void:
	if not _new_day.is_empty():
		SandPalette.set_today(_new_day)
		_new_day = ""


func _make_transition_blocker() -> ColorRect:
	var blocker := ColorRect.new()
	blocker.color = Color(0, 0, 0, 0)
	blocker.anchor_right = 1.0
	blocker.anchor_bottom = 1.0
	blocker.mouse_filter = Control.MOUSE_FILTER_STOP
	blocker.visible = false
	return blocker


## 表示中の画面を screen へ切り替える(GameDesign.md 9章「画面の移り変わり」)。地形の画面どうしは地形が動いて
## つながり、そうでない画面が混ざるときはクロスフェードにする。遷移中に別の遷移が始まっても破綻しないよう、
## 進行中のTweenをkillしてから作り直す。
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
	if screen == home_screen or screen is ChoiceScreen:
		_hub = screen
		_trail.clear()

	for s in _screens:
		if s != previous and s != screen:
			s.visible = false
			s.modulate.a = 1.0
			_set_screen_running(s, false)

	_set_screen_running(screen, true)
	_fade_tween = create_tween()
	var land := screen as SandScreen
	if land != null:
		_take_new_day()
	if land != null and previous is SandScreen:
		_transition_blocker.visible = false
		SoundBank.play(SoundBank.Sfx.SHIFT)
		(previous as SandScreen).hand_over(land, -1 if going_back else 1, _fade_tween)
	else:
		_cross_fade(screen, previous, going_back)
	_fade_tween.finished.connect(_on_transition_finished.bind(screen, previous))

	# BGMの切り替えは画面遷移のハブであるここ1箇所で行い、画面ごとに書き散らさない
	# (Architecture.md 9章)。対局が終わって結果パネルが出ている間は対局画面が止める。
	MusicPlayer.play(_track_for(screen))
	_refresh_wait_banner()
	if screen is ChallengeScreen or screen in [home_screen, _puzzle_picker_screen]:
		screen.opened()


func _cross_fade(screen: Control, previous: Control, going_back: bool) -> void:
	if screen is SandScreen:
		(screen as SandScreen).settle()
	if not screen.visible:
		screen.modulate.a = 0.0
	screen.visible = true
	_transition_blocker.visible = true
	_fade_tween.set_parallel(true)
	_fade_tween.tween_property(screen, "modulate:a", 1.0, SCREEN_FADE_DURATION)
	if previous != null:
		_fade_tween.tween_property(previous, "modulate:a", 0.0, SCREEN_FADE_DURATION)
	# 待機画面から対局の前の場面へは、同じ絵のまま替わるので横へ動かさない(GameDesign.md 11章)。
	if screen != card_match_screen or SandLand.here() != MeetingSpot.POSE:
		ScreenTransitionFx.apply(_fade_tween, screen, previous, going_back, SCREEN_FADE_DURATION)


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
