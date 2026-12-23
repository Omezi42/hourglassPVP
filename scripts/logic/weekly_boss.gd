class_name WeeklyBoss
extends RefCounted
## 今週の主(GameDesign.md 27章「今週の主」、Architecture.md 10.15節)。
## 週の通し番号から主と作戦を決める。乱数を使わないので、どの端末でも同じになる。

const NAME := "今週の主"
## 競う数字を1つの数に詰める桁と、手番の少なさを「大きいほど良い」へ裏返す基準。
const SCALE := 1000
const MOST := 999


static func boss_of(week: String) -> SoloGateData:
	var bosses := SoloGateLibrary.contested()
	return bosses[posmod(GameWeek.number_of(week), bosses.size())]


## 主の数と作戦の数が互いに素なので、全部の組を1度ずつ通ってから一回りする。
static func cpu_deck_of(week: String) -> String:
	var decks := CardCpuDecks.deck_ids()
	return decks[posmod(GameWeek.number_of(week), decks.size())]


## 順位を決める数。大きいほうが上。
static func score_of(boss: SoloGateData, turns: int, hp: int) -> int:
	var few_turns := MOST - clampi(turns, 0, MOST)
	var much_hp := clampi(hp, 0, MOST)
	if boss.contest == SoloGateData.Contest.MUCH_HP:
		return much_hp * SCALE + few_turns
	return few_turns * SCALE + much_hp


## 競う数字の言葉(「7手番」「残りHP 24」)。
static func main_text(boss: SoloGateData, turns: int, hp: int) -> String:
	return hp_text(hp) if boss.contest == SoloGateData.Contest.MUCH_HP else turns_text(turns)


static func other_text(boss: SoloGateData, turns: int, hp: int) -> String:
	return turns_text(turns) if boss.contest == SoloGateData.Contest.MUCH_HP else hp_text(hp)


static func turns_text(turns: int) -> String:
	return "%d手番" % turns


static func hp_text(hp: int) -> String:
	return "残りHP %d" % hp


## 何を競うかの1行。
static func contest_text(boss: SoloGateData) -> String:
	var what := "残りHPの多さ" if boss.contest == SoloGateData.Contest.MUCH_HP else "手番の少なさ"
	return "%sは %sを競う" % [boss.display_name, what]
