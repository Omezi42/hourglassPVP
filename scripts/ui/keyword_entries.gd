class_name KeywordEntries
extends RefCounted
## キーワード辞書の中身(GameDesign.md 17章)。語 → 表示名・説明・実演・分類 の対応と
## 並び順を1箇所へ集める(Autoloadを使わずstaticで持つ流儀)。
##
## **`CardEnums` は「語と文を返す」既存の責務のまま変えない。**並び順・分類・実演の
## 割り当ては辞書側の関心であり、対局のロジックが読む語彙へ表示の都合を混ぜないため。
##
## **その語を持つ砂時計は表へ書かず `CardLibrary` から実行時に集める**
## (カードを1枚足したときに辞書を書き換える作業が発生しないようにするため)。

## 項目の種類。常在の能力とトリガーは別々の enum のため、値を1つの整数へ混ぜない。
enum Kind { KEYWORD, TRIGGER }

const CATEGORY_NAMES := {Kind.KEYWORD: "常在", Kind.TRIGGER: "きっかけ"}

## 語の説明。札の全文(`CardWords.MEANING`)より詳しく、起こらない場合まで書く。
const DESCRIPTIONS := {
	CardEnums.Keyword.GUARD: "相手は、この砂時計しか攻撃できない。ほかの砂時計もプレイヤーも狙えなくなる。",
	CardEnums.Keyword.GLASS: "はじめに受けるダメージを、1度だけなかったことにする。",
	CardEnums.Keyword.PIERCE: "砂時計を攻撃して余ったぶんのダメージが、相手プレイヤーに届く。",
	CardEnums.Keyword.QUICK: "出したターンから攻撃できる。",
	CardEnums.Keyword.STILL: "ターンが終わっても砂が落ちない。体力が減らないぶん、攻撃力も増えない。",
	CardEnums.Keyword.POISON: "戦ってダメージを与えると、その砂時計をかならず砕く。",
	CardEnums.Keyword.LIFESTEAL: "ダメージを与えると、そのぶん自分のHPを回復する。",
	CardEnums.Keyword.DOUBLE_STRIKE: "1ターンに2回攻撃できる。",
	CardEnums.Keyword.DAMAGE_BOOST: "戦って与えるダメージが2倍になる。",
}
const TRIGGER_DESCRIPTIONS := {
	CardEnums.Trigger.ON_PLAY: "手札から場に出したときに、1度だけ起こる。",
	CardEnums.Trigger.ON_FLIP: "反転するたびに起こる。反転は毎ターンできるので、何度でも起こせる。",
	CardEnums.Trigger.ON_DEATH: "この砂時計が砕けたときに起こる。",
	CardEnums.Trigger.ON_TURN_END: "自分のターンの終わり、砂が1粒落ちる直前に起こる。場にいるあいだ、毎ターン起こる。",
	CardEnums.Trigger.ON_DAMAGED: "ダメージを受けたときに起こる。硝子で防いだときと、そのまま砕けたときは起こらない。",
}

## 語にする5種 → 語にしない3種 → トリガー5種の順に並べる。
## 語にするものを先に置くのは、カードの面へ出ているぶん引かれる回数が多いため。
const ORDER: Array[Array] = [
	[Kind.KEYWORD, CardEnums.Keyword.GUARD],
	[Kind.KEYWORD, CardEnums.Keyword.GLASS],
	[Kind.KEYWORD, CardEnums.Keyword.PIERCE],
	[Kind.KEYWORD, CardEnums.Keyword.QUICK],
	[Kind.KEYWORD, CardEnums.Keyword.STILL],
	[Kind.KEYWORD, CardEnums.Keyword.DOUBLE_STRIKE],
	[Kind.KEYWORD, CardEnums.Keyword.POISON],
	[Kind.KEYWORD, CardEnums.Keyword.LIFESTEAL],
	[Kind.TRIGGER, CardEnums.Trigger.ON_PLAY],
	[Kind.TRIGGER, CardEnums.Trigger.ON_FLIP],
	[Kind.TRIGGER, CardEnums.Trigger.ON_DEATH],
	[Kind.TRIGGER, CardEnums.Trigger.ON_TURN_END],
	[Kind.TRIGGER, CardEnums.Trigger.ON_DAMAGED],
]


## 辞書に載る全項目。1件は {"kind": Kind, "value": int}。
static func all_entries() -> Array[Dictionary]:
	var entries: Array[Dictionary] = []
	for pair in ORDER:
		entries.append({"kind": pair[0], "value": pair[1]})
	return entries


static func keyword_entry(keyword: int) -> Dictionary:
	return {"kind": Kind.KEYWORD, "value": keyword}


static func trigger_entry(trigger: int) -> Dictionary:
	return {"kind": Kind.TRIGGER, "value": trigger}


## 見出しに出す語。札に書かれているとおりの言い方にする(札に無い語をここだけで見せると、
## 同じ能力の呼び名が2つになるため。GameDesign.md 17章)。
static func title(entry: Dictionary) -> String:
	var value: int = int(entry["value"])
	if int(entry["kind"]) == Kind.TRIGGER:
		return str(CardWords.WHEN[CardEnums.trigger_name(value)])
	if CardEnums.is_named(value):
		return CardEnums.keyword_name(value)
	return str(CardWords.BRIEF[value]).replace(CardWords.LINE, "")


static func description(entry: Dictionary) -> String:
	var value: int = int(entry["value"])
	if int(entry["kind"]) == Kind.TRIGGER:
		return str(TRIGGER_DESCRIPTIONS.get(value, ""))
	return str(DESCRIPTIONS.get(value, ""))


## 札の全文の「いつ」に書かれた言葉(「守護」「砕けたとき」)が指す項目。引けない言葉なら空。
static func entry_of_words(head: String) -> Dictionary:
	for pair in ORDER:
		var value: int = pair[1]
		var words: String = (
			CardWords.WHEN[CardEnums.trigger_name(value)]
			if pair[0] == Kind.TRIGGER
			else CardWords.MEANING[value][0]
		)
		if words == head:
			return {"kind": pair[0], "value": value}
	return {}


static func category(entry: Dictionary) -> String:
	return str(CATEGORY_NAMES.get(int(entry["kind"]), ""))


## 実演に使う1枚と、見せる段({"card": CardData, "kind": int})。見せられなければ空。
## **その語を持つ砂時計のうち、持っている能力がいちばん少ない1枚**を選ぶ
## (ほかの能力が混ざらず、その語の働きだけが映るため)。同じ数ならコストの小さいほう。
static func demo(entry: Dictionary) -> Dictionary:
	var value: int = int(entry["value"])
	var kind := (
		CardEffectPlan.trigger_kind(value)
		if int(entry["kind"]) == Kind.TRIGGER
		else CardEffectPlan.keyword_kind(value)
	)
	if kind < 0:
		return {}
	var best: CardData = null
	var best_size := 0
	for card in cards_with(entry):
		var kinds := CardEffectPlan.kinds(card)
		if not kinds.has(kind):
			continue
		var plain := kinds.size() + card.effects.size()
		if best == null or plain < best_size or (plain == best_size and card.cost < best.cost):
			best = card
			best_size = plain
	if best == null:
		return {}
	return {"card": best, "kind": kind}


## その語を持つ砂時計。砂術は札に「出したとき」と書かないので数えない。全カードから毎回集めるため、
## カードを追加したときに辞書側を書き換える必要がない。
static func cards_with(entry: Dictionary) -> Array[CardData]:
	var found: Array[CardData] = []
	var value: int = int(entry["value"])
	var is_trigger: bool = int(entry["kind"]) == Kind.TRIGGER
	for card in CardLibrary.all_cards():
		if is_trigger:
			if not card.is_spell and _has_trigger(card, value):
				found.append(card)
		elif card.has_keyword(value):
			found.append(card)
	return found


static func _has_trigger(card: CardData, trigger: int) -> bool:
	for effect in card.effects:
		if effect != null and effect.trigger == trigger:
			return true
	return false
