class_name CardMatchSolo
extends RefCounted
## ソロモードの対局(GameDesign.md 27章、Architecture.md 10.15節)。
##
## 特殊ルールは `SoloBattleRules`、進み具合は `SoloProgress` が持ち、ここは対局そのものを
## 既存のCPU戦の経路(`_begin_state()`)へ薄く重ねるだけを持つ。`CardMatchPuzzle` と同じ
## `_screen` 参照を持つ切り出し(Architecture.md 4.0節)。

## 対局画面を閉じて元の画面へ戻る。
signal finished

## 結果の「デッキを替える」で閉じた。戻った画面がデッキ選択を続けて開く。
var wants_deck_change := false
## 直前の対局で受け取ったもの(戻った画面の演出用)。
var last_won := false

var _screen: Control
var _panel: CardChallengeResult
var _plaque: SoloMatchPlaque
var _challenge: SoloChallenge = null
var _rules: SoloBattleRules = null
var _settled := false


func _init(screen: Control) -> void:
	_screen = screen
	_panel = CardChallengeResult.new()
	_panel.quit_pressed.connect(_leave.bind(false))
	_panel.deck_pressed.connect(_leave.bind(true))
	_panel.retry_pressed.connect(_start_again)
	_panel.log_pressed.connect(func() -> void: _screen._log.set_open(true))
	add_result_panel(screen, _panel)
	# 札は直前の手の列と同じ層へ置く(始まりの場面・引き直し・結果の下)。
	_plaque = SoloMatchPlaque.new(screen, self)
	screen.add_child(_plaque)
	screen.move_child(_plaque, screen._history.get_index() + 1)


## 結果の画面を対局画面へ置く。**ログより奥に差し込む**——結果の画面の「ログ」で開いたログが
## パネルの下へ隠れないように(閉じると結果の画面へ戻る。GameDesign.md 27章)。
static func add_result_panel(screen: Control, panel: CardChallengeResult) -> void:
	screen.add_child(panel)
	screen.move_child(panel, screen._log.get_index())


## いま挑戦中か。終局の受け口が結果の画面を出し分けるのに使う。
func active() -> bool:
	return _challenge != null


func apply_layout(layout: CardMatchLayout) -> void:
	_plaque.apply_layout(layout)


func start(challenge: SoloChallenge) -> void:
	_settled = false
	wants_deck_change = false
	last_won = false
	_panel.visible = false
	_count_start(challenge)
	SoloProgress.mark_tried(StageReward.current_uid())
	# **`_reset_for_new_match()` は画面の後始末として `close()` を呼び、挑戦を消す。**
	# 済ませてから控える(`CardMatchPuzzle`と同じ穴。Architecture.md 10.12節)。
	_screen._reset_for_new_match()
	_challenge = challenge
	_begin_battle()
	_plaque.start(_challenge)
	CardMatchArrange.place_history(_screen, _screen.layout)


## 同じ相手へもう一度。手加減は、関門を1つ越えたらもう付かない。
func _start_again() -> void:
	var uid := StageReward.current_uid()
	_challenge.gentle = _challenge.gentle and SoloProgress.crossed_count(uid) == 0
	start(_challenge)


func close() -> void:
	_challenge = null
	_rules = null
	_settled = false
	_panel.visible = false
	_plaque.close()
	CardMatchArrange.place_history(_screen, _screen.layout)


func _leave(for_deck: bool) -> void:
	wants_deck_change = for_deck
	finished.emit()


## `MatchState.match_ended` のあと、手の演出が終わってから呼ばれる。
func on_match_ended() -> void:
	if _challenge == null or _settled:
		return
	_settled = true
	var state: MatchState = _screen.state
	var won: bool = state != null and state.winner == _screen.my_side
	last_won = won
	_settle(state, won)


## 対局を1つ作る。中身はCPU戦と同じ経路(`_begin_state()`)で、特殊ルールを `SoloBattleRules` で重ねる。
func _begin_battle() -> void:
	_screen._cpu = CardCpuStrategy.new()
	_screen._cpu.difficulty = _challenge.difficulty()
	_screen._interactive = true
	_screen._match_kind = CurrencyRules.MatchKind.NONE
	_screen.my_side = MatchState.Side.A
	_screen.bar_for(MatchState.Side.A).display_name = AccountService.display_name()
	_screen.bar_for(MatchState.Side.A).icon_id = AccountService.icon_id()
	_screen.bar_for(MatchState.Side.A).title_id = AccountService.title_id()
	_screen.foe_bar.display_name = _challenge.foe_name()
	_screen.foe_bar.icon_id = UserProfileLibrary.CPU_ICON_ID
	_screen.foe_bar.title_id = UserProfileLibrary.CPU_TITLE_ID
	_screen._set_playmats(AccountService.playmat_id(), PlaymatLibrary.CPU_ID)
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	_screen._begin_state(
		SoloBattleRules.own_deck(_challenge),
		SoloBattleRules.foe_deck(_challenge),
		rng.randi_range(1, 1 << 30),
		true
	)
	_rules = SoloBattleRules.new()
	_rules.progressed.connect(_plaque.refresh)
	_rules.apply(_screen.state, _screen.my_side, _challenge)
	# 帯は `_begin_state()` で一度24を出している。戻してから出し直し、差を被弾の演出にしない。
	_screen._own_bar.reset()
	_screen._foe_bar.reset()
	_screen._cpu_ctl.begin_mulligan()
	# `_begin_state()` は自分の呼び出しの中で一度 `refresh()` しているが、その後の
	# `apply()` がHP・盤面を上書きするため、これが無いと差し替え後の
	# 局面が次の操作まで画面へ反映されない(`CardMatchPuzzle.start()`と同じ理由)。
	_screen.refresh()


func _settle(state: MatchState, won: bool) -> void:
	var uid := StageReward.current_uid()
	var turns := SoloBattleRules.own_turns(state)
	var hp_left := int(state.hp[_screen.my_side])
	var earned := SoloRewards.Earned.new()
	if won:
		earned = SoloProgress.record_win(uid, _challenge, turns, hp_left)
		if _challenge.is_weekly() and earned.is_best:
			WeeklyBossBoard.submit(uid, _challenge.week, turns, hp_left)
	_count_end(state, won, uid)
	PlayTimeService.record(
		PlayTimeService.KIND_SOLO, _screen.elapsed_seconds(), state.turn_count, won
	)
	DailyMissionService.commit(uid, won, state.turn_count)
	var gold := _grant_gold(uid, won, state.turn_count, earned)
	var gifts := StageReward.new()
	gifts.unlock(uid, earned.milestones)
	_panel.show_for(_outcome(state, won, turns, earned, gold, gifts))


## 初めての報酬があればその額、無ければCPU戦と同じ砂金(GameDesign.md 27章「受け取るもの」)。
## **通信は待たない**——結果の表示を通信で止めない扱いは、対局の砂金と同じ。
func _grant_gold(uid: String, won: bool, moves: int, earned: SoloRewards.Earned) -> MatchReward:
	if earned.gold <= 0:
		return _screen._outcome.grant(CurrencyRules.MatchKind.CPU, won, moves, uid)
	var result := CurrencyRules.first_clear(
		earned.gold, moves, AccountService.bonus_win_count_today()
	)
	var pending := StageReward.new()
	pending.grant_gold(uid, int(result["amount"]), int(result["bonus"]))
	var reward := MatchReward.of(result)
	if pending.gold_pending:
		reward.add(CardChallengeResult.PENDING_NOTE)
	return reward


## 結果の画面の中身(GameDesign.md 27章「結果の画面」)。
func _outcome(
	state: MatchState,
	won: bool,
	turns: int,
	earned: SoloRewards.Earned,
	gold: MatchReward,
	gifts: StageReward
) -> CardChallengeResult.Outcome:
	var gate := _challenge.gate
	var outcome := CardChallengeResult.Outcome.new()
	outcome.cleared = won
	outcome.reward = gifts
	outcome.earned = gold
	outcome.card = _screen.decider.stands_for(state)
	outcome.show_log = true
	outcome.offers_deck = true
	outcome.quit_label = "今週の主へ" if _challenge.is_weekly() else "関門へ"
	outcome.eyebrow = _challenge.belongs_to()
	outcome.stage_name = "%s ・ %s" % [gate.display_name, _challenge.foe_name()]
	if won:
		_write_win(outcome, turns, int(state.hp[_screen.my_side]))
		if earned.is_best:
			outcome.cleared_note = "自己最高"
		return outcome
	_write_loss(outcome, state)
	outcome.tray_title = "特殊ルール"
	outcome.tray_text = gate.description
	return outcome


func _write_win(outcome: CardChallengeResult.Outcome, turns: int, hp_left: int) -> void:
	var gate := _challenge.gate
	# 生き延びる・空にするは、相手のHPを0にしても勝てる。
	if _rules.decided and gate.win_condition == SoloGateData.WinCondition.SURVIVE_TURNS:
		outcome.summary_lead = "最後まで生き延びた"
	elif _rules.decided:
		outcome.summary_lead = "相手の場を空にした"
	elif _challenge.is_weekly() and gate.contest == SoloGateData.Contest.FEW_TURNS:
		outcome.summary_value = turns
		outcome.summary_tail = "手番で勝利"
	else:
		outcome.summary_lead = "自分のHP"
		outcome.summary_value = hp_left
		outcome.summary_tail = "を残して勝利"


func _write_loss(outcome: CardChallengeResult.Outcome, state: MatchState) -> void:
	var foe := MatchState.other_side(_screen.my_side)
	match _challenge.gate.win_condition:
		SoloGateData.WinCondition.SURVIVE_TURNS:
			outcome.summary_lead = "生き延びるまで あと"
			outcome.summary_value = remaining()
			outcome.summary_tail = "手番"
		SoloGateData.WinCondition.DESTROY_ALL_ENEMY_UNITS:
			outcome.summary_lead = "相手の場に あと"
			outcome.summary_value = remaining()
			outcome.summary_tail = "体"
		_:
			outcome.summary_lead = "相手のHP あと"
			outcome.summary_value = maxi(int(state.hp[foe]), 0)


## 特殊な勝利条件の残りの数(GameDesign.md 27章「対局中の札」)。持たない関門は-1。
func remaining() -> int:
	return SoloBattleRules.remaining_for(_screen.state, _screen.my_side, _challenge.gate)


func _count_start(challenge: SoloChallenge) -> void:
	var step := FunnelService.GATE_START
	if challenge.is_weekly():
		step = FunnelService.WEEKLY_BOSS_START
	elif challenge.gate.is_boss():
		step = FunnelService.BOSS_START
	FunnelService.reach_solo_start(step, challenge.level)


func _count_end(state: MatchState, won: bool, uid: String) -> void:
	if _challenge.is_weekly():
		if won:
			FunnelService.reach(FunnelService.WEEKLY_BOSS_WIN)
		return
	if _challenge.gate.is_boss():
		if won:
			FunnelService.reach(FunnelService.BOSS_WIN)
		return
	FunnelService.reach_first_gate(_first_end(state, won))
	if won:
		FunnelService.reach_gates_crossed(_challenge.gate.id, SoloProgress.crossed_count(uid))


## 最初の関門の終わり方。プレイヤーの投了は負けではなく「途中で抜けた」に数える(GameDesign.md 22章)。
func _first_end(state: MatchState, won: bool) -> String:
	if won:
		return FunnelService.GATE_FIRST_WIN
	if state.end_reason == MatchState.EndReason.SURRENDER and not _rules.decided:
		return FunnelService.GATE_FIRST_QUIT
	return FunnelService.GATE_FIRST_LOSE
