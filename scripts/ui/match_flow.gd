class_name MatchFlow
extends RefCounted
## 対局へ入る・戻る・続ける行き来(GameDesign.md 9章・11章・13章、Architecture.md 4.0.6節)。`Main` の行数の上限のための切り出し。
## 対局へ入った画面を控えておき、終わったらそこへ帰す。関門と今週の主は `SoloFlow` が入り口を持つ。

## 対局が終わったら帰す画面。
var return_screen: Control

var _main: Control
## 結果の「デッキを替える」で、選び終えたら始めるもう1局。
var _again := Callable()


func _init(main: Control) -> void:
	_main = main


## 対局画面を出す。`from` は、終わったら帰す画面。
func enter(from: Control) -> void:
	return_screen = from
	_main._show_only(_main._match_screen())


## 対局画面を後から作ったときに `Main` が呼ぶ。
func listen(screen: Control) -> void:
	screen.connect("back_pressed", _on_back)
	screen.connect("matchmaking_pressed", _on_matchmaking_requested)
	screen.connect("deck_pressed", _on_deck_requested)
	screen.connect("gate_pressed", _on_gate_requested)
	screen.connect("rules_pressed", _on_rules_requested)


# --- 入る ---------------------------------------------------------------


## 誘導対局(GameDesign.md 18章)。通常のCPU戦と同じ画面へ入り、指示だけが重なる。
func start_tutorial() -> void:
	FunnelService.reach(FunnelService.TUTORIAL_START)
	_main._match_screen().start_tutorial_match()
	enter(_main.home_screen)


## CPU戦。思考レベルを選んでから始める(GameDesign.md 13章)。
func ask_cpu() -> void:
	_main.deck_flow.ready_then(func() -> void: _main.card_cpu_difficulty_picker.open())


## 先手/後手・相手のデッキなどはCPU戦の設定で決まる。
func start_cpu(settings: CpuMatchSettings) -> void:
	_again = start_cpu.bind(settings)
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var deck := settings.pick_foe_deck(rng)
	_main._match_screen().start_cpu_match(
		CardDeckSave.selected_deck(), deck["cards"], -1, deck["name"], settings
	)
	enter(_main._hub)


## ランクマッチ(GameDesign.md 11章・28章)。専用画面へ入り、その画面がキューへの参加まで行う。
func ask_ranked() -> void:
	if _main.card_ranked_match_screen.is_waiting():
		_main._show_only(_main.card_ranked_match_screen)
		return
	FunnelService.reach(FunnelService.ONLINE_TRY)
	_ready_for_ranked()


func _ready_for_ranked() -> void:
	_main.deck_flow.ready_then(_begin_ranked, _main._hub, CardDeckListScreen.FIGHT, true)


func _begin_ranked() -> void:
	_main._show_only(_main.card_ranked_match_screen)
	_main.card_ranked_match_screen.begin_match()


## 配置フェーズが無いため、デッキと山札の種を交換したらそのまま対局へ入る。`is_ranked` を立てて段位を結果に反映させる。
## 他の画面にいる間に見つかったら、帯で知らせてから移り、対局後はその画面へ戻す(GameDesign.md 11章)。
func on_ranked_found(match_id: String, my_side: int, opponent_uid: String) -> void:
	_main.waiting_cpu.finish()
	_again = _begin_ranked
	var ranked: CardRankedMatchScreen = _main.card_ranked_match_screen
	var from: Control = _main._hub
	if _main.wait_banner.visible:
		_main.wait_banner.show_found()
		await _main.get_tree().create_timer(RankedWaitBanner.FOUND_NOTICE_SECONDS).timeout
		if _main._active_screen != ranked:
			from = _main._active_screen
	_main._match_screen().start_online_match(
		ranked.deck, NetSession.client, match_id, my_side, false, opponent_uid, true, true
	)
	enter(from)


## ルームマッチは専用画面へ直行する。デッキはその画面の中でも選び直せる(GameDesign.md 9章)。
func ask_room() -> void:
	FunnelService.reach(FunnelService.ONLINE_TRY)
	_main.deck_flow.ready_then(_open_room, _main._hub, CardDeckListScreen.USE)


func _open_room() -> void:
	_main.card_room_screen.open()
	_main._show_only(_main.card_room_screen)


## ルームマッチ画面の「変更」。
func change_room_deck() -> void:
	_main.deck_flow.pick_for(_main.card_room_screen, _main.card_room_screen.open)


## 持ち時間の入/切は部屋の設定であり、ここで対局画面まで運ぶ(GameDesign.md 5章)。
## 対局が終わった時点でその部屋はもう無いため、戻り先はルームマッチ画面ではなく選ぶ画面。
func on_room_found(match_id: String, my_side: int, opponent_uid: String, time_limit: bool) -> void:
	_main._match_screen().start_online_match(
		CardDeckSave.selected_deck(),
		NetSession.client,
		match_id,
		my_side,
		true,
		opponent_uid,
		time_limit
	)
	enter(_main._hub)


## 切断した対局へ戻る(GameDesign.md 11章)。戻れなかった場合も画面はそのまま出し、
## 理由を1行で示す(対局画面側が文言を出す)。
func resume_online(record: Dictionary) -> void:
	_again = _begin_ranked
	enter(_main.home_screen)
	await _main._match_screen().resume_online_match(NetSession.client, record)
	_main.home_screen.refresh_entries()


## リーサルパズル(GameDesign.md 24章)。一覧で選んだ1問を対局画面で解く。
func start_puzzle(stage: PuzzleStageData) -> void:
	if DailyPuzzle.is_daily(stage):
		FunnelService.reach(FunnelService.DAILY_PUZZLE)
	_main._match_screen().puzzle.start(stage)
	enter(_main.puzzle_picker_screen)


## エンドレス(同章)。押すたびに同梱の問題集から1問を選ぶ。
func start_endless() -> void:
	_main._match_screen().puzzle.start(EndlessPuzzles.next(), true)
	enter(_main.puzzle_picker_screen)


## 待機画面の「待っている間CPUと対戦する」(GameDesign.md 11章)。CPUのデッキを読む間に
## キャンセル・マッチ成立で待機画面を離れていたら始めない。
func start_waiting_cpu(screen: Control) -> void:
	var deck: Dictionary = await WaitingCpuDeck.pick(NetSession.client)
	if _main._active_screen != screen or screen.queue == null:
		return
	_main.waiting_cpu.begin(screen)
	_main._match_screen().start_cpu_match(
		screen.deck, deck["cards"], -1, CardCpuDecks.foe_name(deck)
	)
	enter(screen)


## 知らせで「マッチングする」を選んだ。CPU戦を打ち切り、待機画面で通常の待機へ戻す。
func leave_waiting_cpu(screen: Control) -> void:
	_main._match_screen().abandon_match()
	_main._show_only(screen, true)
	screen.resume_waiting()


# --- 出る ---------------------------------------------------------------


## 対局画面から戻るときは、必ずポーリングを止めてから離れる(Architecture.md 6.1節)。
func _on_back() -> void:
	if ReplayLaunch.requested():
		return
	await _main.card_match_screen.stop_networking()
	if not _main.solo_flow.return_from_match(return_screen):
		_main.show_again(return_screen)
	_settle()


## 対局のあいだに変わったものを読み直し、待機の状態を解く。
func _settle() -> void:
	_main.home_screen.refresh_account()
	# 対局は待機状態(ボタンの無効化)を残したまま始まるため、戻った時点で解く。
	_main.home_screen.reset_entries()
	if _main._card_room_screen != null:
		_main._card_room_screen.reset_after_match()
	# 待っている間のCPU戦から戻ったときだけ、キューを残して待機を続ける(GameDesign.md 11章)。
	var ranked: CardRankedMatchScreen = _main.card_ranked_match_screen
	if _main.waiting_cpu.finish() == ranked:
		ranked.resume_waiting()
	else:
		ranked.reset_after_match()


## 結果の「再度マッチング」。対局画面の状態・通信を片付けてから待機画面を開く。
func _on_matchmaking_requested() -> void:
	_main._match_screen().abandon_match()
	_settle()
	_ready_for_ranked()


## 結果の「デッキを替える」。選んだデッキで次の1局を始める。やめたら、対局へ入った画面へ帰す。
func _on_deck_requested() -> void:
	_main._match_screen().abandon_match()
	_settle()
	var ranked := _again == _begin_ranked
	_main.deck_flow.pick_for(return_screen, _again, CardDeckListScreen.FIGHT, ranked)


## 誘導対局の結果の「最初の関門へ」(GameDesign.md 18章)。ホームを経ずに関門の画面へ進む。
## ホームを開いた扱いにして、ここで閉じても次の起動で誘導対局へ戻さない。
func _on_gate_requested() -> void:
	_main._match_screen().abandon_match()
	UiState.mark_home_seen()
	_main.home_screen.reset_entries()
	_main.solo_flow.show(_main.solo_flow.gate_screen)


## 初めてのCPU戦の敗北の結果から、ルール画面へ(GameDesign.md 9章)。読み終えたら、対局へ入った画面へ戻る。
func _on_rules_requested() -> void:
	_main._match_screen().abandon_match()
	_settle()
	_main._on_rules_requested()
