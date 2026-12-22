class_name SoloStatus
extends RefCounted
## ソロモードの入口に添える、遠征・今週の遠征・リーサルパズルの状態の言葉(GameDesign.md 9章・24章・27章)。
## ホームと、ソロモードを選ぶ画面で共用する。

const EXPEDITION_NEW := "作戦を選んで出発"
const EXPEDITION_MOST := "最多 %d勝"
const EXPEDITION_CLEARS := "踏破 %d回"
const EXPEDITION_RESUME := "続きから進める"
const EXPEDITION_RUN := "%s  %d勝"
const EXPEDITION_HP := "HP %d/%d"
const PUZZLE := "1手番で仕留める"
const WEEKLY_NEW := "未挑戦 ・ %s"
const WEEKLY_RUNNING := "%d段目 ・ HP %d"
const WEEKLY_DONE := "%d勝で終了"
const WEEKLY_DONE_RANK := "%d勝で終了 ・ %d位"
const WEEKLY_DONE_OUTSIDE := "%d勝で終了 ・ 圏外"

var uid := ""
## 続いている遠征。無ければ null。
var run: SoloRun
var daily: PuzzleStageData
var daily_cleared := false


static func current() -> SoloStatus:
	var made := SoloStatus.new()
	made.uid = NetSession.uid()
	made.run = SoloProgress.load_run(made.uid)
	made.daily = DailyPuzzle.today()
	made.daily_cleared = (made.daily != null and PuzzleProgress.is_cleared(made.uid, made.daily.id))
	return made


func expedition_line() -> String:
	if run == null:
		return EXPEDITION_NEW
	return EXPEDITION_RUN % [CardCpuDecks.name_of(run.theme_id), run.wins]


func expedition_note() -> String:
	if run == null:
		return "  ".join(expedition_rows())
	return EXPEDITION_HP % [run.hp, run.max_hp]


## 選ぶ画面で星図の下に置く2行。続いている遠征は作戦と勝った数・HP、無ければこれまでの記録。
func expedition_rows() -> PackedStringArray:
	if run == null:
		return [
			EXPEDITION_MOST % SoloProgress.best_wins(uid),
			EXPEDITION_CLEARS % SoloProgress.clears(uid),
		]
	return [expedition_line(), expedition_note()]


## 今日の1問の状態。無い日は空。
func puzzle_note() -> String:
	if daily == null:
		return ""
	return DailyPuzzle.done_line(uid) if daily_cleared else DailyPuzzle.open_line(uid)


## 今日の1問がまだ解かれずに待っているか。
func puzzle_waiting() -> bool:
	return daily != null and not daily_cleared


## 未挑戦 / 遠征中の段とHP / 終えた勝った数と順位(順位は読み込めたときだけ)。
func weekly_line() -> String:
	var week := WeeklyExpedition.current_week()
	var result := SoloProgress.weekly_result(uid, week)
	if not result.is_empty():
		return _weekly_done(week, int(result.get("wins", 0)))
	var weekly := SoloProgress.weekly_run(uid, week)
	if weekly == null:
		return WEEKLY_NEW % WeeklyExpedition.DEADLINE_TEXT
	return WEEKLY_RUNNING % [weekly.floor + 1, weekly.hp]


## 終えた週の順位がまだ読めていなければ読む。読めたら true(1行を書き直す)。
func fetch_weekly_rank() -> bool:
	var week := WeeklyExpedition.current_week()
	if uid.is_empty() or WeeklyBoard.has_cache(week):
		return false
	if SoloProgress.weekly_result(uid, week).is_empty():
		return false
	await WeeklyBoard.load_top(week)
	return WeeklyBoard.has_cache(week)


func _weekly_done(week: String, wins: int) -> String:
	if not WeeklyBoard.has_cache(week):
		return WEEKLY_DONE % wins
	var rank := WeeklyBoard.cached_rank(week, uid)
	return WEEKLY_DONE_OUTSIDE % wins if rank <= 0 else WEEKLY_DONE_RANK % [wins, rank]
