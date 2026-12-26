class_name SoloStatus
extends RefCounted
## ソロモードの入口に添える、関門・今週の主・リーサルパズルの状態の言葉(GameDesign.md 9章・24章・27章)。
## ホームと、ソロモードを選ぶ画面で共用する。

const GATES_NEW := "最初の関門に挑む"
const GATES_CROSSED := "越えた関門 %d / %d"
const BOSS_NEXT := "あと%dつで %s"
const BOSS_SOON := "あと%dつで主"
const BOSS_BEATEN := "倒した主 %d / %d"
const PUZZLE := "1手番で仕留める"
const WEEKLY_OPEN := "まだ倒していません"
const WEEKLY_RANK := "%d位"
const WEEKLY_OUTSIDE := "圏外"

var uid := ""
var daily: PuzzleStageData
var daily_cleared := false


static func current() -> SoloStatus:
	var made := SoloStatus.new()
	made.uid = NetSession.uid()
	made.daily = DailyPuzzle.today()
	made.daily_cleared = (made.daily != null and PuzzleProgress.is_cleared(made.uid, made.daily.id))
	return made


func gate_line() -> String:
	var crossed := SoloProgress.crossed_count(uid)
	if crossed == 0:
		return GATES_NEW
	return GATES_CROSSED % [crossed, SoloGateLibrary.all_gates().size()]


## 次の主まで。全部現れていれば、倒した主の数。`short` は主の名前を省く(縦のホーム)。
func gate_note(short := false) -> String:
	var next := SoloProgress.next_boss(uid)
	if next == null:
		return BOSS_BEATEN % [SoloProgress.beaten_count(uid), SoloGateLibrary.all_bosses().size()]
	var left := next.opens_at - SoloProgress.crossed_count(uid)
	return BOSS_SOON % left if short else BOSS_NEXT % [left, next.display_name]


## 今日の1問の状態。無い日は空。
func puzzle_note() -> String:
	if daily == null:
		return ""
	return DailyPuzzle.DONE_LINE if daily_cleared else DailyPuzzle.OPEN_LINE


## 今日の1問の状態に添える語(「3日連続」「次は0:00」)。無ければ空。
func puzzle_tail() -> String:
	if daily == null:
		return ""
	return DailyPuzzle.done_tail(uid) if daily_cleared else DailyPuzzle.open_tail(uid)


## 今日の1問がまだ解かれずに待っているか。
func puzzle_waiting() -> bool:
	return daily != null and not daily_cleared


## 今週の主の名前。
func weekly_name() -> String:
	return WeeklyBoss.boss_of(GameWeek.current()).display_name


## 今週の主をまだ倒していない / 自己最高 / 順位(順位は読み込めたときだけ)。
func weekly_state() -> String:
	var week := GameWeek.current()
	var best := SoloProgress.weekly_best(uid, week)
	if best.is_empty():
		return WEEKLY_OPEN
	if not WeeklyBossBoard.has_cache(week):
		return WeeklyBoss.main_text(WeeklyBoss.boss_of(week), int(best["turns"]), int(best["hp"]))
	var rank := WeeklyBossBoard.cached_rank(week, uid)
	return WEEKLY_OUTSIDE if rank <= 0 else WEEKLY_RANK % rank


## 倒した週の順位がまだ読めていなければ読む。読めたら true(1行を書き直す)。
func fetch_weekly_rank() -> bool:
	var week := GameWeek.current()
	if uid.is_empty() or WeeklyBossBoard.has_cache(week):
		return false
	if SoloProgress.weekly_best(uid, week).is_empty():
		return false
	await WeeklyBossBoard.load_top(week)
	return WeeklyBossBoard.has_cache(week)
