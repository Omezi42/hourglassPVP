class_name CardChallengeResult
extends ResultScene
## リーサルパズルとソロモードの結果(GameDesign.md 24章・27章「結果の画面」)。
##
## 場面は対局の結果(`CardMatchResult`)と同じ `ResultScene`。出すのは勝敗の内訳ではなく、
## 「解けたか」「何が手に入ったか」「次に何をするか」。
## 砂には、クリアなら受け取った報酬、失敗ならヒント(遠征の結果)を置く。

signal next_pressed
signal retry_pressed
signal quit_pressed
signal log_pressed

const CLEARED_HEAD := "クリア!"
const FAILED_HEAD := "とどかなかった"

var _outcome: Outcome


## 結果へ渡す中身。組み立ては呼び出し側(`CardMatchPuzzle` / `CardMatchSolo`)が持つ。
class Outcome:
	var cleared := false
	## 決着をつけたカード。
	var card: CardData = null
	## 「リーサルパズル ・ 第1問」のような所属の1行。
	var eyebrow := ""
	## 問題名・ステージ名。空なら行ごと出さない(エンドレス)。
	var stage_name := ""
	## ひとことは「前 + 大きな数字 + 後」。数字が負なら数字を出さない。
	var summary_lead := ""
	var summary_value := -1
	var summary_tail := ""
	## 失敗したときに砂へ書くこと(ヒント / 遠征の結果)。
	var tray_title := ""
	var tray_text := ""
	var reward: StageReward = null
	## 「次の問題へ」。空なら次が無い。
	var next_label := ""
	## 空でなければ、板をこの1つだけにする(`quit_pressed`を出す)。
	## ソロモード(GameDesign.md 27章)の「道へ戻る」「遠征を終える」で使う。
	var single_action_label := ""
	var show_log := false
	## 正解のときだけ砂へ小さく出す1行(今日の1問の「次の問題は明日0:00」)。
	var cleared_note := ""


func show_for(outcome: Outcome) -> void:
	_outcome = outcome
	var sheet := Sheet.new()
	sheet.risen = outcome.cleared
	sheet.card = outcome.card
	sheet.eyebrow = outcome.eyebrow
	sheet.head = CLEARED_HEAD if outcome.cleared else FAILED_HEAD
	if not outcome.stage_name.is_empty():
		sheet.lines = [outcome.stage_name]
	sheet.value_lead = outcome.summary_lead
	sheet.value = outcome.summary_value
	sheet.value_tail = outcome.summary_tail
	_fill_sand(sheet, outcome)
	_choose_actions(sheet, outcome)
	open(sheet)


func _fill_sand(sheet: Sheet, outcome: Outcome) -> void:
	if not outcome.cleared:
		if not outcome.tray_text.is_empty():
			sheet.tray = ResultTray.words.bind(outcome.tray_title, outcome.tray_text)
		return
	var reward := outcome.reward
	if reward != null:
		sheet.gold = reward.gold
		if reward.gold_pending:
			sheet.notes.append("砂金は次に接続できたときに反映")
		if reward.is_empty() and reward.already_cleared:
			sheet.notes.append("クリア済み(報酬は初回のみ)")
		if not reward.cards().is_empty() or not reward.icons().is_empty():
			sheet.tray = ResultTray.gifts.bind(reward)
	if not outcome.cleared_note.is_empty():
		sheet.notes.append(outcome.cleared_note)


## 次にいちばん押されるものを板に、残りを小さい板にする(GameDesign.md 24章の表)。
func _choose_actions(sheet: Sheet, outcome: Outcome) -> void:
	var again := action("もう一度", retry_pressed.emit)
	var quit := action("一覧へ", quit_pressed.emit)
	var next := action(outcome.next_label, next_pressed.emit)
	var has_next := not outcome.next_label.is_empty()
	if not outcome.single_action_label.is_empty():
		sheet.main = action(outcome.single_action_label, quit_pressed.emit)
	elif not outcome.cleared:
		sheet.main = again
		sheet.small.append_array([next, quit] if has_next else [quit])
	elif has_next:
		sheet.main = next
		sheet.small.append_array([again, quit])
	else:
		sheet.main = quit
		sheet.small.append(again)
	if outcome.show_log:
		sheet.small.append(action("ログ", log_pressed.emit))
