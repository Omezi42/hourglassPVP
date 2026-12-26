class_name SoloChallenge
extends RefCounted
## ソロモードの1局ぶんの挑戦(GameDesign.md 27章、Architecture.md 10.15節)。
## 誰に・どの強さで・どのデッキで挑むか。画面・対局・自動対局の測定が同じ1つを読む。

## 強さ。越えた強さの記録にも使うため、0は「まだ越えていない」。
enum Level { NONE, BEGINNER, NORMAL, EXPERT }

const LEVELS: Array[Level] = [Level.BEGINNER, Level.NORMAL, Level.EXPERT]
const LEVEL_NAMES: Array[String] = ["", "初級", "中級", "上級"]
const OWN_DECK_NAME := "あなたのデッキ"
## 関門を1つも越えていないあいだ、相手のHPから引く量。
const GENTLE_HP_CUT := 10

var gate: SoloGateData
var level := Level.EXPERT
## 相手の作戦(`CardCpuDecks` のid)。自分のデッキの写しを使う相手では空。
var cpu_deck := ""
## 自分のデッキ(`CardData` の配列)。
var deck: Array = []
## 今週の主なら、その週のid。関門の画面からの挑戦は空。
var week := ""
## 相手のHPを減らす手加減。
var gentle := false


static func at_gate(p_gate: SoloGateData, p_level: Level, p_deck: Array) -> SoloChallenge:
	var made := SoloChallenge.new()
	made.gate = p_gate
	made.level = Level.EXPERT if p_gate.is_boss() else p_level
	made.cpu_deck = p_gate.cpu_deck
	made.deck = p_deck
	return made


static func of_week(p_week: String, p_deck: Array) -> SoloChallenge:
	var made := at_gate(WeeklyBoss.boss_of(p_week), Level.EXPERT, p_deck)
	made.cpu_deck = WeeklyBoss.cpu_deck_of(p_week)
	made.week = p_week
	return made


func is_weekly() -> bool:
	return not week.is_empty()


func difficulty() -> CardCpuStrategy.Difficulty:
	match level:
		Level.BEGINNER:
			return CardCpuStrategy.Difficulty.BEGINNER
		Level.NORMAL:
			return CardCpuStrategy.Difficulty.NORMAL
	return CardCpuStrategy.Difficulty.EXPERT


## 相手の名前(「速攻」)。
func foe_name() -> String:
	return foe_name_of(gate, cpu_deck)


static func foe_name_of(p_gate: SoloGateData, p_cpu_deck: String) -> String:
	if p_gate.foe_uses_player_deck:
		return OWN_DECK_NAME
	return CardCpuDecks.foe_name_of(p_cpu_deck)


## 相手の狙い1行。
static func aim_of(p_gate: SoloGateData, p_cpu_deck: String) -> String:
	if p_gate.foe_uses_player_deck:
		return "同じカードをどう使うかの勝負になる"
	return CardCpuDecks.summary_of(p_cpu_deck)


## 対局の始めに相手のHPへ足す量。手加減は、もともと少ない関門では合わせて `GENTLE_HP_CUT` まで。
func foe_hp_delta() -> int:
	var bonus := gate.foe_hp_bonus
	return mini(bonus, maxi(bonus, 0) - GENTLE_HP_CUT) if gentle else bonus


## 所属(「関門」「主」「今週の主」)。
func belongs_to() -> String:
	if is_weekly():
		return WeeklyBoss.NAME
	if gate.is_boss():
		return "主"
	return "関門"


## 所属の横に添える強さ(「上級」)。強さを選ばない主は空。
func level_name() -> String:
	return "" if is_weekly() or gate.is_boss() else LEVEL_NAMES[level]
