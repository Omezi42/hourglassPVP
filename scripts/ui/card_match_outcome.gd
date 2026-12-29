class_name CardMatchOutcome
extends RefCounted
## 終局後の後始末(リプレイの保存・砂金の付与・戦績の記録)。
## `CardMatchReplay` 等と同じく `_screen` 参照を持つ切り出しで、
## `card_match_screen.gd` が1000行の上限に達したため分けている。
## 画面の private メンバを読むのは、既存の切り出しクラスと同じ流儀(Architecture.md 4.0節)。

## 練習ルールのCPU戦(GameDesign.md 13章)の結果の画面の行。
const PRACTICE_LINE := "練習ルールのため、報酬と戦績の対象外"
## 最後の手が送り終わるのを待つ上限。届かないまま待ち続けないための保険。
const SEND_WAIT_FRAMES := 600

## 初日の結果の画面へ添える、明日のミッションの1行(GameDesign.md 23章)。
const TOMORROW_MISSION := "明日のミッション"
const TOMORROW_MISSION_FORMAT := "%s(%s %d)"

## 直近の `finish()` が、結果の画面へ「ルール」への導線を出すべき局か(初めてのCPU戦の敗北。GameDesign.md 9章)。
var rules_hint := false
## 直近の `finish()` で動いた段位(ランクマッチだけ)。
var rank: RankChange

var _screen: Control


func _init(screen: Control) -> void:
	_screen = screen


## 受け取ったもの(砂金。CPU戦ははじめの7日の明日のぶんを続ける)を返し、リプレイと戦績を残す。
func finish(kind: int, deck: Array) -> MatchReward:
	rules_hint = false
	rank = null
	var state: MatchState = _screen.state
	if state.winner < 0:
		return MatchReward.new()
	var won: bool = state.winner == _screen.my_side
	# 練習ルールの対局は砂金・デイリー・戦績・1局の時間のどれにも数えない(GameDesign.md 13章)。
	if _screen._cpu_settings != null and _screen._cpu_settings.is_practice():
		FunnelService.reach(FunnelService.MATCH_END)
		var practice := MatchReward.new()
		practice.add(PRACTICE_LINE)
		return practice
	var uid := _uid()
	var is_tutorial: bool = _screen._tutorial.ran_this_match
	# 誘導対局は最後の盤面が1手番で終わるため、手数の下限を満たした1局として数える(GameDesign.md 18章)。
	var moves := (
		maxi(state.turn_count, CurrencyRules.MIN_MOVES) if is_tutorial else state.turn_count
	)
	# 戦績へ入れる前に決める(入れたあとでは、いまの敗北が「前にも負けた」に数えられる)。
	rules_hint = (
		kind == CurrencyRules.MatchKind.CPU
		and not won
		and not is_tutorial
		and _never_lost_to_cpu(uid)
	)
	# 誘導対局は台本どおりに指すだけで、成績ではない(GameDesign.md 19章)。
	if not is_tutorial:
		MatchStats.record(uid, kind, won, state.turn_count, deck)
		MatchStatsService.push(_screen._client, uid, kind, won, state.turn_count, deck)
		if kind == CurrencyRules.MatchKind.CPU:
			PlayTimeService.record(
				PlayTimeService.KIND_CPU, _screen.elapsed_seconds(), state.turn_count, won
			)
	FunnelService.reach(
		FunnelService.MATCH_END if kind == CurrencyRules.MatchKind.CPU else FunnelService.ONLINE_END
	)
	var cpu: CardCpuStrategy = _screen._cpu as CardCpuStrategy
	if kind == CurrencyRules.MatchKind.CPU and cpu != null and not is_tutorial:
		FunnelService.reach_first_cpu_end(cpu.difficulty, deck)
	DailyMissionService.commit(uid, won, moves)
	save_replay()
	_submit_record(kind)
	if kind == CurrencyRules.MatchKind.RANKED and not uid.is_empty():
		rank = RankChange.of(won, state.turn_count)
		RankProgress.apply_result(_screen._client, _screen, uid, won, state.turn_count)
	var reward := grant(kind, won, moves, uid)
	if kind == CurrencyRules.MatchKind.CPU:
		reward.add_parts(WelcomeDays.tomorrow_line())
		reward.add_parts(tomorrow_mission_line())
	return reward


## CPU戦で1度も負けていないか(これから記録する対局は含めない)。
func _never_lost_to_cpu(uid: String) -> bool:
	var totals := MatchStats.totals(uid, CurrencyRules.MatchKind.CPU)
	return int(totals["games"]) <= int(totals["wins"])


## その端末で初めて遊んだ日だけ、明日のミッションを1つ予告する。以前から遊んでいる端末には控えが無く、出さない。
static func tomorrow_mission_line() -> PackedStringArray:
	var first_day := UiState.first_play_date()
	if first_day.is_empty() or first_day != DailyMissionService.today():
		return []
	var mission := DailyMissionService.tomorrow_preview()
	if mission.is_empty():
		return []
	var about := [mission["text"], CurrencyRules.CURRENCY_NAME, int(mission["reward"])]
	return [TOMORROW_MISSION, TOMORROW_MISSION_FORMAT % about]


## 分析用の記録(GameDesign.md 22章)。**オンライン対戦だけ**が対象で、CPU戦・
## リプレイ再生では呼ばれない。ランクマッチは過去のランダムと同じ「見知らぬ人との対戦」として残す。**完了を待たない**(結果の画面の表示を通信で止めないため。
## 砂金の付与が既に通っている扱いと同じ)。失敗しても画面には何も出さない。
func _submit_record(kind: int) -> void:
	if not MatchRecordService.is_recorded_kind(kind):
		return
	if _screen._client == null or _screen._match_id.is_empty():
		return
	# 最後の手が届いてから読む。自分の投了・時間切れは終局と同時に送られるため、
	# 待たずに読むと棋譜の末尾が欠ける。届かないまま止まらないよう上限を置く。
	var waited := 0
	while _screen._online != null and _screen._online.is_busy() and waited < SEND_WAIT_FRAMES:
		waited += 1
		await _screen.get_tree().process_frame
	await MatchRecordService.submit(_screen._client, _screen._match_id, kind, _screen.state)


## 砂金の付与(GameDesign.md 15章)。**判定はキャッシュから即座に行い、実際の加算
## (通信)は待たない。**オフラインでも遊べるCPU戦で結果表示が止まらないようにするため。
func grant(kind: int, won: bool, moves: int, uid: String) -> MatchReward:
	var result := CurrencyRules.evaluate(
		kind,
		won,
		moves,
		AccountService.cpu_reward_count_today(),
		AccountService.bonus_win_count_today()
	)
	var amount: int = int(result.get("amount", 0))
	if amount > 0 and NetSession.client != null and not uid.is_empty():
		AccountService.grant(
			NetSession.client,
			uid,
			amount,
			kind == CurrencyRules.MatchKind.CPU,
			int(result.get("bonus", 0))
		)
	return MatchReward.of(result)


## オンライン対戦のリプレイとして matches/{id} へ finished_at/winner を書く(GameDesign.md 12章)。
## CPU戦は棋譜を残さない。
func save_replay() -> void:
	var state: MatchState = _screen.state
	var winner := "a" if state.winner == MatchState.Side.A else "b"
	if _screen._client == null or _screen._match_id.is_empty():
		return
	var uid: String = _screen._client.auth.uid if _screen._client.auth != null else ""
	ReplayService.mark_finished(_screen._client, _screen._match_id, winner, uid)


func _uid() -> String:
	if NetSession.client == null or NetSession.client.auth == null:
		return ""
	return NetSession.client.auth.uid
