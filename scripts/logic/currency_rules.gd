class_name CurrencyRules
extends RefCounted
## 砂金(通貨)の獲得量と、報酬の対象になる条件をまとめた表(GameDesign.md 15章)。
## 数値をUI・対局画面へ散らさないよう、判定はすべてこのクラスを通す。

## 対局の種別。報酬額はこの種別で決まる。
## ローカル対戦(pass&play)・リプレイ再生は「自分が1人のプレイヤーとして
## 対局した」とは言えないため、NONEとして報酬の対象外にする。
enum MatchKind { NONE, RANDOM, ROOM, CPU, RANKED }

const CURRENCY_NAME := "砂金"

## 種別ごとの [勝利, 敗北] の獲得量。負けても入るのは、勝てないプレイヤーが
## 一切貯められない状態を避けるため。ランクマッチが厚いのは、相手が必要で
## 自分の都合だけでは繰り返せないため。RANDOM は過去のフリーの対戦の種別で、同額のまま残す。
const REWARDS := {
	MatchKind.RANDOM: [30, 10],
	MatchKind.ROOM: [10, 5],
	MatchKind.CPU: [5, 2],
	MatchKind.RANKED: [30, 10],
}

## これに満たない手数で終わった対局は報酬の対象外。開始直後に投了して
## 短時間で繰り返すことを防ぐ。
const MIN_MOVES := 6
## CPU戦とソロモードで、合わせて1日に報酬を得られる回数の上限。上限に達しても対局自体は遊べる。
const CPU_DAILY_LIMIT := 10
## 1日3勝ボーナス(GameDesign.md 15章)。毎日最初のこの数の勝利に、固定額を足す。
const BONUS_WIN_LIMIT := 3
const BONUS_WIN_AMOUNT := 20


## 残高を画面へ出すときの文字列。**表記はここ1箇所で決める**——以前はホーム・ショップ・
## アカウントがそれぞれ「砂金:0」「砂金 0」「砂金: 0」と3通りに書いており、
## 同じ値が画面ごとに違う顔で出ていた。3桁ごとの区切りは、プレイマット(3000)のように
## 桁が伸びる品が並ぶため入れる。
static func label_text(amount: int) -> String:
	return "%s %s" % [CURRENCY_NAME, amount_text(amount)]


## 数値だけを3桁区切りで返す。「+30 砂金」のように語順が違う場所が使う。
static func amount_text(amount: int) -> String:
	var digits := str(absi(amount))
	var grouped := ""
	for i in digits.length():
		if i > 0 and (digits.length() - i) % 3 == 0:
			grouped += ","
		grouped += digits[i]
	return ("-" if amount < 0 else "") + grouped


## 判定結果を返す。`bonus_wins_today` は今日すでにボーナスを得た勝ち数。
## `at_unix_time` は日曜イベント判定の基準時刻(テスト用。負値なら現在時刻)。
## {"amount": int, "reason": String, "sunday": bool, "bonus": int}
##   amount … 実際に加算する額(0なら対象外)
##   reason … 対象外だった理由。結果パネルに1行として出す(対象なら空文字)
##   sunday … 日曜イベントの倍率が掛かったかどうか
##   bonus  … 1日3勝ボーナスの何勝目か(0ならボーナス無し)
static func evaluate(
	kind: MatchKind,
	won: bool,
	move_count: int,
	cpu_today: int,
	bonus_wins_today: int,
	at_unix_time: float = -1.0
) -> Dictionary:
	if not REWARDS.has(kind):
		return {"amount": 0, "reason": ""}
	if move_count < MIN_MOVES:
		return {"amount": 0, "reason": "%d手未満の対局では%sを獲得できません" % [MIN_MOVES, CURRENCY_NAME]}
	if kind == MatchKind.CPU and cpu_today >= CPU_DAILY_LIMIT:
		return {
			"amount": 0,
			"reason": "CPU戦とソロモードで%sを獲得できるのは、合わせて1日%d戦までです" % [CURRENCY_NAME, CPU_DAILY_LIMIT]
		}
	var pair: Array = REWARDS[kind]
	var amount: int = int(pair[0] if won else pair[1])
	# 日曜イベント(GameDesign.md 15章・28章)はランクマッチが対象。
	var sunday := (
		(kind == MatchKind.RANDOM or kind == MatchKind.RANKED)
		and SundayEventRules.is_active(at_unix_time)
	)
	if sunday:
		amount *= SundayEventRules.REWARD_MULTIPLIER
	# ボーナスは日曜の倍率を掛けない固定額(その日の区切りであり、種別で差をつけないため)
	var bonus := 0
	if won and bonus_wins_today < BONUS_WIN_LIMIT:
		bonus = bonus_wins_today + 1
		amount += BONUS_WIN_AMOUNT
	return {"amount": amount, "reason": "", "sunday": sunday, "bonus": bonus}


## ソロモードの初めての報酬(GameDesign.md 27章)。1日の上限に数えず、1日3勝ボーナスだけを足す。
static func first_clear(gold: int, move_count: int, bonus_wins_today: int) -> Dictionary:
	var bonus := 0
	if move_count >= MIN_MOVES and bonus_wins_today < BONUS_WIN_LIMIT:
		bonus = bonus_wins_today + 1
		gold += BONUS_WIN_AMOUNT
	return {"amount": gold, "reason": "", "sunday": false, "bonus": bonus}


## 額に添える内訳(日曜イベント・3勝ボーナス)。無ければ空。
static func bonus_note(result: Dictionary) -> String:
	var note := "(日曜イベント)" if bool(result.get("sunday", false)) else ""
	var bonus: int = int(result.get("bonus", 0))
	if bonus > 0:
		note += "(%d勝ボーナス %d/%d)" % [BONUS_WIN_LIMIT, bonus, BONUS_WIN_LIMIT]
	return note
