class_name CardMatchResult
extends ResultScene
## 対局の結果(GameDesign.md 9章「結果とログ」)。場面そのものは `ResultScene` が持ち、ここは勝敗から中身を決める。

signal rematch_pressed
signal matchmaking_pressed
signal home_pressed
signal log_pressed
## 誘導対局の結果の「遠征へ」(GameDesign.md 18章)。
signal expedition_pressed
## 初めてのCPU戦の敗北で出す「ルール」への導線(GameDesign.md 9章)。
signal rules_pressed

## 板に置く、次にいちばん押されるもの。
enum Next { HOME, REMATCH, MATCHMAKING, EXPEDITION }

const EXPEDITION_LABEL := "遠征へ"
const REMATCH_LABEL := "もう一度"
const HOME_LABEL := "ホームへ"
## 初めてのCPU戦の敗北で、内訳の下へ1行だけ出す導線。最適手や勝ち筋は書かない。
const RULES_LINK_TEXT := "分からないところは「ルール」で読み返せます"


## 結果を出すのに要るもの。
class Outcome:
	extends RefCounted
	var state: MatchState
	## 見ている側。負なら「先手の勝利」と第三者の視点で書く。
	var my_side := MatchState.Side.A
	var next := Next.HOME
	var decider: MatchDecider
	var reward: MatchReward
	## 自分・相手の順の名前。
	var names: Array[String] = ["あなた", "相手"]
	## 初めてのCPU戦の敗北。
	var rules_hint := false


func show_for(outcome: Outcome) -> void:
	var state := outcome.state
	var own: int = outcome.my_side if outcome.my_side >= 0 else MatchState.Side.A
	var foe := MatchState.other_side(own)
	var decider := outcome.decider if outcome.decider != null else MatchDecider.new()
	var sheet := Sheet.new()
	sheet.risen = outcome.my_side < 0 or state.winner < 0 or state.winner == outcome.my_side
	sheet.card = decider.stands_for(state)
	sheet.head = _head(state.winner, outcome.my_side)
	sheet.lines = ["%s   総手数 %d手" % [decider.reason(state), state.turn_count]]
	sheet.scores = [[outcome.names[0], state.hp[own]], [outcome.names[1], state.hp[foe]]]
	if outcome.reward != null:
		sheet.gold = outcome.reward.gold
		sheet.gold_note = outcome.reward.note
		sheet.notes = outcome.reward.lines
	if outcome.rules_hint and outcome.next != Next.EXPEDITION:
		sheet.link = RULES_LINK_TEXT
		sheet.link_press = rules_pressed.emit
	_choose_actions(sheet, outcome.next)
	open(sheet)


func _head(winner: int, my_side: int) -> String:
	if winner < 0:
		return "引き分け"
	if my_side < 0:
		return "%sの勝利" % ("先手" if winner == MatchState.Side.A else "後手")
	return "勝利" if winner == my_side else "敗北"


## 誘導対局は次の一歩を1つに絞る(GameDesign.md 18章)。
func _choose_actions(sheet: Sheet, next: Next) -> void:
	var home := action(HOME_LABEL, home_pressed.emit)
	var log_action := action("ログ", log_pressed.emit)
	match next:
		Next.EXPEDITION:
			sheet.main = action(EXPEDITION_LABEL, expedition_pressed.emit)
		Next.REMATCH:
			sheet.main = action(REMATCH_LABEL, rematch_pressed.emit, "同じデッキでもう1局")
			sheet.small = [log_action, home]
		Next.MATCHMAKING:
			sheet.main = action("再度マッチング", matchmaking_pressed.emit, "同じデッキで次の相手を探す")
			sheet.small = [log_action, home]
		_:
			sheet.main = home
			sheet.small = [log_action]
