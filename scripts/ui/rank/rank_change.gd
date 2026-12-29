class_name RankChange
extends RefCounted
## ランクマッチ1局で動いた段位(GameDesign.md 28章「段位が変わったとき」)。
## 結果の画面は通信を待たずに出すので、砂金と同じく手元の値から決める(書き込みは `RankProgress.apply_result()`)。

var before: RankStanding
var after: RankStanding
## 対局の前の値。書き込みが済むと手元の値は変わるので、控えておく。
var _was := {}


## 段位の動かない対局(総手数の少ない対局)では null。
static func of(won: bool, move_count: int) -> RankChange:
	if move_count < RankProgress.MIN_MOVES:
		return null
	var change := RankChange.new()
	change._was = RankProgress.standing()
	change.before = RankStanding.from(change._was)
	change.after = RankStanding.from(RankProgress.after(change._was, won))
	return change


func promoted() -> bool:
	return RankRules.compare_tier(after.tier, before.tier) > 0


## 前の段位の★のうち、対局のあとに灯っている数。昇格したときは全部が灯る。
func stars_after() -> int:
	return RankRules.star_requirement(before.tier) if promoted() else after.stars


## 昇格する直前の、★が全部灯った姿。
func full() -> RankStanding:
	var standing := RankStanding.from(_was)
	standing.stars = stars_after()
	return standing
