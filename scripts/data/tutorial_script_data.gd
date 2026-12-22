class_name TutorialScriptData
extends Resource
## 誘導対局の台本(GameDesign.md 18章、Architecture.md 4.1.5節)。
## 3つの始まりの局面と、**両者の手をすべて決めた並び**を持つ。カードの調整で成立しなくなったときに
## `.tres` だけを直せば済むよう、台本をコードへ書かない。
## 成立は `tools/tests/tutorial_script_tests.gd` が確かめる。

const RESOURCE_PATH := "res://resources/tutorial/tutorial_script.tres"
const OWN_REF := "own%d"
const FOE_REF := "foe%d"

## 始まりの局面。並び順に解く。
@export var boards: Array[PuzzleStageData] = []
## 両者の手を順に並べた台本本体。添字が手順の番号(ファネル・スキップの記録)になる。
## 各要素は以下の形の Dictionary:
##   stage: 何番目の局面の手か(`boards` の添字)
##   side: "a"(プレイヤー) / "b"(CPU) / "info"(読むだけ、行動を持たない)
##   kind: "play" / "attack" / "flip" / "flip_right" / "end_turn"
##   card_id: kind=="play" のとき出すカードのid
##   ref: kind=="play" のとき、置いた駒をこの名前で後の手から参照できるように覚える
##   actor_ref: kind in ["attack","flip"] のとき、手を指す駒の参照名
##   target_kind: kind=="attack" のとき "unit"(相手の駒) / "face"(本体)
##   target_ref: 攻撃(駒)/反転権の対象の参照名
##   target_side: kind=="flip_right" のとき対象の陣営。"own" / "foe"
##   text: 手を指すまで出す文("b" のときはCPUが指すのを待つ間の文)。`[ ]` で囲んだ語が琥珀になる
##   done: 手を終えたときの説明。押すまで残る。無ければすぐ次の手へ進む
##   topic: 説明を読んでいる間に光らせる数字("stats"/"foe_hp"/"guard")
##   topic_ref: topic in ["stats","guard"] のとき、光らせる駒の参照名
## 始めから置いてある駒の参照名は `own<枠>` / `foe<枠>`。
@export var steps: Array[Dictionary] = []


## その局面にプレイヤーの `kind` の手があるか。使わない部品を隠すのに使う(GameDesign.md 18章)。
func uses(stage: int, kind: String) -> bool:
	for step in steps:
		if (
			int(step.get("stage", 0)) == stage
			and str(step.get("side", "")) == "a"
			and str(step.get("kind", "")) == kind
		):
			return true
	return false


## その局面の最初の手の番号。
func first_step_of(stage: int) -> int:
	for i in steps.size():
		if int(steps[i].get("stage", 0)) == stage:
			return i
	return steps.size()


## 始めから置いてある駒の参照名の表。
static func placed_refs(state: MatchState, my_side: int) -> Dictionary:
	var refs := {}
	var foe := MatchState.other_side(my_side)
	for slot in MatchState.BOARD_SIZE:
		if state.board[my_side][slot] != null:
			refs[OWN_REF % slot] = state.board[my_side][slot]
		if state.board[foe][slot] != null:
			refs[FOE_REF % slot] = state.board[foe][slot]
	return refs


## 局面を組むあいだだけ使う山札。局面に出る駒だけで埋める(ほかの絵を読み込ませないため)。
func filler_deck(stage: int) -> Array:
	var board := boards[stage]
	var cards: Array = []
	for row in board.own_units + board.foe_units:
		var parsed := PuzzleStageData.parse_unit(row)
		if not parsed.is_empty():
			cards.append(parsed["card"])
	for id in board.hand_ids:
		cards.append(CardLibrary.find_by_id(id))
	var deck: Array = []
	for i in MatchState.DECK_SIZE:
		deck.append(cards[i % cards.size()])
	return deck
