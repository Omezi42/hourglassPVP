class_name SoloRewards
extends RefCounted
## ソロモードで受け取るもの(GameDesign.md 27章「受け取るもの」)。

## 関門を初めて越えたとき(`SoloChallenge.Level` の順)。
const GATE_GOLD: Array[int] = [0, 30, 40, 60]
const BOSS_GOLD := 100
const WEEKLY_GOLD := 100
## 節目の条件の種類(越えた関門の数・倒した主の数)。
const GATES := "gates"
const BOSSES := "bosses"
## 節目の限定カードとアイコン。`id` は保存データに残るため変えない。
const MILESTONES: Array[Dictionary] = [
	{"id": "solo_wins_2", "gates": 2, "card_set": "solo_chime", "icon": ""},
	{"id": "solo_wins_4", "gates": 4, "card_set": "solo_ward", "icon": ""},
	{"id": "solo_cleared", "bosses": 1, "card_set": "solo_goad", "icon": "glow"},
]


## 1局の勝ちで新しく届いたもの。
class Earned:
	extends RefCounted
	## 初めての報酬の砂金。0なら、CPU戦と同じ砂金になる。
	var gold := 0
	var milestones: Array[Dictionary] = []
	## 今週の主の自己最高を更新した。
	var is_best := false


## 越えていた強さ `from` から `to` までの、まだ受け取っていない砂金。
static func gate_gold(from: int, to: int) -> int:
	var total := 0
	for level in range(from + 1, to + 1):
		total += GATE_GOLD[level]
	return total


## 節目で届くカードの名前。
static func card_name(milestone: Dictionary) -> String:
	var ids := CardSetLibrary.card_ids(milestone["card_set"])
	return CardLibrary.find_by_id(ids[0]).display_name


## まだ受け取っていない節目のうち、届いたもの。
static func reached(gates: int, bosses: int, already: Array) -> Array[Dictionary]:
	return MILESTONES.filter(
		func(one: Dictionary) -> bool:
			var there: bool = gates >= one.get("gates", 0) and bosses >= one.get("bosses", 0)
			return there and not already.has(one["id"])
	)
