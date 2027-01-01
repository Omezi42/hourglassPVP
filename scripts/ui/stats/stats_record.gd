class_name StatsRecord
extends RefCounted
## 戦績の画面に出す数字(GameDesign.md 19章)。`MatchStats` の記録を、名前と先頭の器を引いた形にする。

## いま保存していない構築(消したデッキ・受け取ったデッキなど)の見出し。
const UNKNOWN_DECK_NAME := "いま保存していない構築"
const PRESET_NAME := "%s(プリセット)"
const TRIAL_NAME := "%s(お試し)"
const KINDS := {
	CurrencyRules.MatchKind.RANKED: "ランクマッチ",
	CurrencyRules.MatchKind.RANDOM: "ランダムマッチ",
	CurrencyRules.MatchKind.ROOM: "ルームマッチ",
	CurrencyRules.MatchKind.CPU: "CPU戦",
}
## これより少ない対局数の構築は薄く出す(数局の勝率は揺れが大きいため)。
const FEW_GAMES := 5

var total := Tally.new()
## 対局のある種類だけ。
var kinds: Array[Tally] = []
## 対局数の多い順。
var decks: Array[Tally] = []


## 1行ぶんの成績。
class Tally:
	extends RefCounted
	var name := ""
	var games := 0
	var wins := 0
	var turns := 0
	## 砂丘の頂に立つ砂時計。名前を引けない構築では null。
	var lead: CardData

	func rate() -> float:
		return float(wins) / float(maxi(games, 1))

	func percent() -> String:
		return StatsRecord.percent_of(rate())

	func average() -> String:
		return "%.1f" % [float(turns) / float(maxi(games, 1))]

	func is_few() -> bool:
		return games < FEW_GAMES


static func percent_of(rate: float) -> String:
	return "%.1f%%" % [100.0 * rate]


static func of(uid: String) -> StatsRecord:
	var record := StatsRecord.new()
	record.total = _tally("", MatchStats.totals(uid))
	for kind: int in KINDS:
		var row := _tally(KINDS[kind], MatchStats.totals(uid, kind))
		if row.games > 0:
			record.kinds.append(row)
	var known := _known_decks()
	for entry: Dictionary in merge_unknown_decks(MatchStats.decks(uid), known):
		var deck: Dictionary = known.get(entry["code"], {})
		var row := _tally(deck.get("name", UNKNOWN_DECK_NAME), entry)
		row.lead = lead_of(deck.get("cards", []))
		record.decks.append(row)
	return record


static func _tally(name: String, from: Dictionary) -> Tally:
	var made := Tally.new()
	made.name = name
	made.games = int(from["games"])
	made.wins = int(from["wins"])
	made.turns = int(from.get("turns", 0))
	return made


## いちばんコストの高い砂時計。同じコストなら図鑑の並びで先のもの。
static func lead_of(cards: Array) -> CardData:
	var lead: CardData = null
	for card in DeckDune.kinds_of(cards):
		if lead == null or card.cost > lead.cost:
			lead = card
	return lead


## 名前を引けない構築(`known` に無い指紋)を1行へ合算し、対局数の多い順に並べ直す。
## 保存の形(指紋ごとの記録)は変えず、画面側だけでまとめる。
static func merge_unknown_decks(rows: Array, known: Dictionary) -> Array:
	var merged: Array = []
	var unknown := {"code": "", "games": 0, "wins": 0}
	var has_unknown := false
	for entry: Dictionary in rows:
		if known.has(entry["code"]):
			merged.append(entry)
			continue
		has_unknown = true
		unknown["games"] = int(unknown["games"]) + int(entry["games"])
		unknown["wins"] = int(unknown["wins"]) + int(entry["wins"])
	if has_unknown:
		merged.append(unknown)
	merged.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["games"] > b["games"])
	return merged


## 指紋 → `{"name":, "cards":}`。**指紋は構築を見分けるための内部の識別子であり、
## そのまま画面へ出すとプレイヤーには読めない文字列が並ぶ**。いま保存しているデッキと
## プリセットから引き直す。
static func _known_decks() -> Dictionary:
	var known := {}
	for preset: Dictionary in CardPresetDecks.PRESETS + CardPresetDecks.TRIALS:
		var cards := CardPresetDecks.deck_of(str(preset["id"]))
		if not cards.is_empty():
			known[CardDeckCode.fingerprint(cards)] = {
				"name": (TRIAL_NAME if preset.has("pack") else PRESET_NAME) % preset["name"],
				"cards": cards
			}
	# 保存したデッキを後から入れる。プリセットをそのまま保存した場合は、
	# プレイヤーが付けた名前のほうを出す。
	for entry: Dictionary in CardDeckSave.list_decks():
		known[CardDeckCode.fingerprint(entry["cards"])] = {
			"name": str(entry["name"]), "cards": entry["cards"]
		}
	return known
