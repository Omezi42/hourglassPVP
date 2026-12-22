class_name MatchReward
extends RefCounted
## 1局で受け取ったもの(GameDesign.md 15章・23章)。結果の画面が数字を大きく、続きの行を小さく置く。

var gold := 0
## 額に添える内訳(「(日曜イベント)」「(3勝ボーナス 1/3)」)。
var note := ""
## 続きの行(報酬の対象外の理由・はじめの7日・明日のミッション)。
var lines: Array[String] = []


static func of(result: Dictionary) -> MatchReward:
	var made := MatchReward.new()
	made.gold = int(result.get("amount", 0))
	if made.gold > 0:
		made.note = CurrencyRules.bonus_note(result)
	else:
		made.add(str(result.get("reason", "")))
	return made


func add(line: String) -> void:
	if not line.is_empty():
		lines.append(line)
