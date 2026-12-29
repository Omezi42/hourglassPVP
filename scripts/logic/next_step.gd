class_name NextStep
extends RefCounted
## 次にやってほしい入口(GameDesign.md 18章)。1局も終えていなければCPU戦、関門に挑んでいなければ関門、
## 今日の1問を解いていなければリーサルパズル。ひとりで必ず進める入口へだけ案内する。

enum Entry { NONE, CPU, GATES, PUZZLE }


static func current() -> Entry:
	var uid := NetSession.uid()
	if int(MatchStats.totals(uid).get("games", 0)) == 0:
		return Entry.CPU
	if not SoloProgress.has_tried(uid):
		return Entry.GATES
	var daily := DailyPuzzle.today()
	if daily != null and not PuzzleProgress.is_cleared(uid, daily.id):
		return Entry.PUZZLE
	return Entry.NONE
