class_name CardMatchResult
extends ResultScene
## 対局の結果(GameDesign.md 9章「結果とログ」)。場面そのものは `ResultScene` が持ち、ここは勝敗から中身を決める。

signal rematch_pressed
signal matchmaking_pressed
signal back_pressed
## 「デッキを替える」。選び直して、次の1局へ。
signal deck_pressed
signal log_pressed
## 誘導対局の結果の「最初の関門へ」(GameDesign.md 18章)。
signal gate_pressed
## 初めてのCPU戦の敗北で出す「ルール」への導線(GameDesign.md 9章)。
signal rules_pressed

## 板に置く、次にいちばん押されるもの。
enum Next { BACK, REMATCH, MATCHMAKING, GATE }

const GATE_LABEL := "最初の関門へ"
const REMATCH_LABEL := "もう一度"
const BACK_LABEL := "戻る"
const DECK_LABEL := "デッキを替える"
## 初めてのCPU戦の敗北で、内訳の下へ1行だけ出す導線。最適手や勝ち筋は書かない。
const RULES_LINK_TEXT := "分からないところは「ルール」で読み返せます"


## 結果を出すのに要るもの。
class Outcome:
	extends RefCounted
	var state: MatchState
	## 見ている側。負なら「先手の勝利」と第三者の視点で書く。
	var my_side := MatchState.Side.A
	var next := Next.BACK
	## 「デッキを替える」を出すか。待っている間のCPU戦は、使うデッキが決まっているため出さない。
	var can_change_deck := false
	var decider: MatchDecider
	var reward: MatchReward
	## 自分・相手の順の名前。
	var names: Array[String] = ["あなた", "相手"]
	## ランクマッチで動いた段位。動かない対局では null。
	var rank: RankChange
	## 初めてのCPU戦の敗北。
	var rules_hint := false


## 昇格したときに、この画面から出る前に見せる場面。1度だけ。
var _promotion: RankChange


func show_for(outcome: Outcome) -> void:
	var state := outcome.state
	var own: int = outcome.my_side if outcome.my_side >= 0 else MatchState.Side.A
	var foe := MatchState.other_side(own)
	var decider := outcome.decider if outcome.decider != null else MatchDecider.new()
	var sheet := Sheet.new()
	sheet.risen = outcome.my_side < 0 or state.winner < 0 or state.winner == outcome.my_side
	sheet.card = decider.stands_for(state)
	sheet.head = _head(state.winner, outcome.my_side)
	# 誘導対局は最後の盤面だけの数字が振り返りにならないため、手に入れたものだけを出す(GameDesign.md 18章)。
	if outcome.next != Next.GATE:
		sheet.lines = ["%s   総手数 %d手" % [decider.reason(state), state.turn_count]]
		sheet.scores = [[outcome.names[0], state.hp[own]], [outcome.names[1], state.hp[foe]]]
	sheet.rank = outcome.rank
	var rose := outcome.rank != null and outcome.rank.promoted()
	_promotion = outcome.rank if rose else null
	if outcome.reward != null:
		sheet.gold = outcome.reward.gold
		sheet.gold_note = outcome.reward.note
		sheet.notes = outcome.reward.lines
	if outcome.rules_hint and outcome.next != Next.GATE:
		sheet.link = RULES_LINK_TEXT
		sheet.link_press = rules_pressed.emit
	_choose_actions(sheet, outcome)
	open(sheet)


func _head(winner: int, my_side: int) -> String:
	if winner < 0:
		return "引き分け"
	if my_side < 0:
		return "%sの勝利" % ("先手" if winner == MatchState.Side.A else "後手")
	return "勝利" if winner == my_side else "敗北"


## 誘導対局は次の一歩を1つに絞る(GameDesign.md 18章)。
func _choose_actions(sheet: Sheet, outcome: Outcome) -> void:
	var back := action(BACK_LABEL, _leave.bind(back_pressed))
	var small := [action("ログ", log_pressed.emit)]
	if outcome.can_change_deck:
		small.append(action(DECK_LABEL, _leave.bind(deck_pressed)))
	match outcome.next:
		Next.GATE:
			sheet.main = action(GATE_LABEL, gate_pressed.emit)
		Next.REMATCH:
			sheet.main = action(REMATCH_LABEL, rematch_pressed.emit, "同じデッキでもう1局")
			sheet.small.assign(small + [back])
		Next.MATCHMAKING:
			sheet.main = action("再度マッチング", _leave.bind(matchmaking_pressed), "同じデッキで次の相手を探す")
			sheet.small.assign(small + [back])
		_:
			sheet.main = back
			sheet.small.assign(small)


## 結果の画面から出る。昇格していたら、先に昇格の場面を見せる(GameDesign.md 28章「段位が変わったとき」)。
func _leave(way: Signal) -> void:
	if _promotion == null:
		way.emit()
		return
	var scene := RankPromotion.new(_promotion)
	_promotion = null
	scene.finished.connect(way.emit)
	visibility_changed.connect(scene.queue_free, CONNECT_ONE_SHOT)
	add_child(scene)
