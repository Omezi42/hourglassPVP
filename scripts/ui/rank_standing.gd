class_name RankStanding
extends RefCounted
## いまの段位の、画面に出す言葉と★(GameDesign.md 28章)。ホームの板と、対局の種類を選ぶ画面で共用する。

const STAR_GAP := 2.4
const EMPTY_ALPHA := 0.24

var tier := RankRules.INITIAL_TIER
var stars := 0
var rating := 0
var days_left := 0
var streak := 0
## 今シーズンの最高段位。
var peak := RankRules.INITIAL_TIER


static func current() -> RankStanding:
	return from(RankProgress.standing())


static func from(standing: Dictionary) -> RankStanding:
	var made := RankStanding.new()
	made.tier = standing["tier"]
	made.stars = standing["stars"]
	made.rating = standing["rating"]
	made.streak = standing["streak"]
	made.peak = standing["peak"]
	made.days_left = RankProgress.days_left_in_season()
	return made


func label() -> String:
	return RankRules.display_name(tier)


## 次の段位まで。プラチナはレート。★が全部灯っていれば(昇格の途中)空。
func next_line() -> String:
	if tier == RankRules.PLATINUM_KEY:
		return "レート %d" % rating
	var need := RankRules.star_requirement(tier)
	if stars >= need:
		return ""
	var next_tier: String = RankRules.advance_stars(tier, need)["tier"]
	return "あと星%dつで %s" % [need - stars, RankRules.display_name(next_tier)]


func season_line() -> String:
	return "シーズン終了まで %d日" % days_left


func stars_width(radius: float) -> float:
	return radius * STAR_GAP * maxi(RankRules.star_requirement(tier) - 1, 0)


## 取った★は砂の色、まだの★は沈めた色。`at` は左端の★の中心。
func draw_stars(item: CanvasItem, at: Vector2, radius: float, palette: SandPalette) -> void:
	if tier == RankRules.PLATINUM_KEY:
		return
	for i in RankRules.star_requirement(tier):
		var points := RankMedal.star_points(at + Vector2(radius * STAR_GAP * i, 0.0), radius)
		var color := palette.accent if i < stars else Color(palette.text, EMPTY_ALPHA)
		ShapePaint.colored_polygon(item.get_canvas_item(), points, color)
