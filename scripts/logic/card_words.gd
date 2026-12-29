class_name CardWords
extends RefCounted
## 札と駒に出す文(GameDesign.md 6章「札での書き方」・Architecture.md 10.25節)。
## カードごとの文は `CardData` の `brief_text` / `board_text` / `full_text` が持ち、
## どのカードでも同じ文になる語の説明と「攻撃はできない」はここが1か所で足す。
## 段落は `[いつ, 何が起こる]` の2つの文字列で、`FOLD` は折り返してよい文節の切れ目。

## 場の一言が入りきらないとき、残す順。器と名前から分からないものほど先に残す。
enum Keep { GRANTED, WORD, OWN, SHOWN }

const FOLD := "|"
const LINE := "\n"
## いつ と 何が起こる の間。
const SPLIT := ":"
const SILENCED := "効果なし"
const NO_ATTACK := "攻撃はできない"
const NO_FLIP := "反転はできない|(反転権でも)"
## 効果で出てくる小さな砂時計は一覧にもデッキにも無いので、出すカードの側で中身を言う。
const TOKEN := "攻撃力%d、|体力%dの|小さな|砂時計"
const TOKEN_WEAK := "体力%dの|小さな|砂時計"
const MORE := "…"
const RECAST := "いま使うと|%s"

## 語の説明(段落)。
const MEANING := {
	CardEnums.Keyword.GUARD: ["守護", "相手は、|この砂時計しか|攻撃できない"],
	CardEnums.Keyword.GLASS: ["硝子", "はじめに受ける|ダメージを、|1度だけ|なかったことにする"],
	CardEnums.Keyword.PIERCE: ["貫通", "砂時計を|攻撃して|余った|ダメージは、|相手のHPに入る"],
	CardEnums.Keyword.QUICK: ["疾走", "出したターンから|攻撃できる"],
	CardEnums.Keyword.STILL: ["静止", "ターンが終わっても|砂が落ちない"],
	CardEnums.Keyword.POISON: ["戦ってダメージを与えると", "その砂時計を|かならず砕く"],
	CardEnums.Keyword.LIFESTEAL: ["ダメージを与えると", "そのぶん|自分のHPを|回復する"],
	CardEnums.Keyword.DOUBLE_STRIKE: ["", "1ターンに|2回攻撃できる"],
	CardEnums.Keyword.DAMAGE_BOOST: ["戦ってダメージを与えるとき", "ダメージが|2倍になる"],
}
## 語だけのカードの手札の一言。
const BRIEF := {
	CardEnums.Keyword.GUARD: "守護",
	CardEnums.Keyword.GLASS: "硝子\nダメージを1度防ぐ",
	CardEnums.Keyword.PIERCE: "貫通 余ったぶんの\nダメージは相手へ",
	CardEnums.Keyword.QUICK: "疾走\nすぐ攻撃できる",
	CardEnums.Keyword.STILL: "静止\n砂が落ちない",
	CardEnums.Keyword.POISON: "傷つけた相手を\nかならず砕く",
	CardEnums.Keyword.LIFESTEAL: "ダメージぶん\nHPを回復",
	CardEnums.Keyword.DOUBLE_STRIKE: "2回攻撃できる",
	CardEnums.Keyword.DAMAGE_BOOST: "攻撃のダメージが\n2倍",
}
## 場の一言。出したターンにしか働かない疾走は、もう済んでいるので出さない。
const STANDING := {
	CardEnums.Keyword.GUARD: "守護",
	CardEnums.Keyword.GLASS: "硝子",
	CardEnums.Keyword.PIERCE: "貫通",
	CardEnums.Keyword.STILL: "静止",
	CardEnums.Keyword.POISON: "傷つけると砕く",
	CardEnums.Keyword.LIFESTEAL: "ダメージぶん HPを回復",
	CardEnums.Keyword.DOUBLE_STRIKE: "2回攻撃",
	CardEnums.Keyword.DAMAGE_BOOST: "ダメージ2倍",
}
## 分類の名前と、札での言い方(絞り込みの語が読む)。
const WHEN := {
	"設置": "出したとき",
	"反転": "反転したとき",
	"余砂": "砕けたとき",
	"落砂": "自分のターンの終わりに",
	"被弾": "傷ついたとき",
	"常在": "",
}
## 足元の輪とガラスの膜でも見える語。
const SHOWN_WORDS: Array[int] = [CardEnums.Keyword.GUARD, CardEnums.Keyword.GLASS]
## 写し取った効果(マスク)の「いつ」の前に添える言葉。
const COPIED := "写した効果"
const BRIEF_ROWS := 2


## 手札の一言。2段まで。能力が無ければ空。
static func brief(card: CardData) -> PackedStringArray:
	if not card.brief_text.is_empty():
		return card.brief_text.split(LINE, false)
	var text := ""
	if not card.keywords.is_empty():
		text = LINE.join(card.keywords.map(func(k: int) -> String: return BRIEF.get(k, "")))
	elif card.cannot_attack:
		text = NO_ATTACK
	return text.split(LINE, false).slice(0, BRIEF_ROWS)


## 場の一言。これから起こることだけを、いまの駒の状態で言う。空白と `FOLD` が、2段に折ってよい所。
static func standing(unit: CardInstance) -> String:
	return joined(standing_words(unit))


## 場の一言を作る語。文 → 残す順(`Keep`)。並びは書く順。
static func standing_words(unit: CardInstance) -> Dictionary:
	if unit.silenced:
		return {SILENCED: Keep.WORD}
	var words := {}
	for keyword in _own_keywords(unit):
		var word: String = STANDING.get(keyword, "")
		if not word.is_empty():
			words[word] = Keep.SHOWN if keyword in SHOWN_WORDS else Keep.WORD
	if not unit.data.board_text.is_empty():
		words[unit.data.board_text] = Keep.OWN
	for effect in unit.granted_effects:
		if not effect.shown_board.is_empty() and not words.has(effect.shown_board):
			words[effect.shown_board] = Keep.GRANTED
	return words


## `words` のうち `kept` だけを1つの文にする。形でも見える語のほかを外したら、続きがあることを `MORE` で示す。
static func joined(words: Dictionary, kept: Array = words.keys()) -> String:
	var said := " ".join(words.keys().filter(func(word: String) -> bool: return word in kept))
	var cut := words.keys().any(
		func(word: String) -> bool: return not word in kept and words[word] != Keep.SHOWN
	)
	return said + MORE if cut else said


## 札の全文。
static func paragraphs(card: CardData) -> Array:
	var found := []
	for keyword in card.keywords:
		found.append(MEANING[keyword])
	found.append_array(_blocks(card.full_text))
	found.append_array(_limits(card))
	# 文の中で名指しした語だけ、意味を添える。
	var said := str(found)
	for effect in card.effects:
		if not CardEnums.is_named(effect.keyword):
			continue
		var granted: Array = MEANING[effect.keyword]
		if not found.has(granted) and str(granted[0]) in said:
			found.append(granted)
	for token in _tokens(card):
		found.append(token)
	return found


## 効果で出す砂時計の中身。カードの文が自分で説明しているものは足さない。
static func _tokens(card: CardData) -> Array:
	var made := []
	var said := card.full_text.split(LINE, false)
	for effect in card.effects:
		if effect.effect_type != CardEnums.EffectType.SUMMON:
			continue
		var token := CardLibrary.find_by_id(effect.card_id)
		if (
			token == null
			or Array(said).any(
				func(t: String) -> bool: return t.begins_with(token.display_name + SPLIT)
			)
		):
			continue
		var health := token.initial_health()
		var about := TOKEN_WEAK % health
		if token.initial_attack > 0:
			about = TOKEN % [token.initial_attack, health]
		var block := [token.display_name, about]
		if not made.has(block):
			made.append(block)
	return made


## 対局中の手札の全文。盤面しだいで変わる量は、いまの値で見せる(数えながら遊ばせないため)。
static func live_paragraphs(state: MatchState, side: int, card: CardData) -> Array:
	var found := paragraphs(card).duplicate(true)
	for effect in card.effects_for(CardEnums.Trigger.ON_PLAY):
		if effect.effect_type != CardEnums.EffectType.DAMAGE_PLAYER_PLUS_FLIPS:
			continue
		var now := CardCastRules.flip_damage(state, side, effect)
		for block: Array in found:
			block[1] = str(block[1]).replace("%dダメージ" % effect.value, "%dダメージ" % now)
	if CardCastRules.recasts(card):
		var source := CardCastRules.recast_source(state, side)
		if source != null:
			found.append(["", RECAST % source.display_name])
	var note := CardPourSandEffects.live_note(state, side, card)
	if not note.is_empty():
		found.append(["", note])
	return found


## 場の駒の全文。与えられた能力を足し、消された能力は出さない。
static func unit_paragraphs(unit: CardInstance) -> Array:
	var found := []
	if unit.silenced:
		found.append(["", SILENCED])
		found.append_array(_limits(unit.data))
		return found
	for keyword in _own_keywords(unit):
		found.append(MEANING[keyword])
	found.append_array(_blocks(unit.data.full_text))
	found.append_array(_limits(unit.data))
	for effect in unit.granted_effects:
		if not effect.shown_text.is_empty():
			found.append_array(_blocks(effect.shown_text))
	return found


## 写し取った駒の全文。出したときの効果は写しても働かないので除く。
static func copied(card: CardData) -> String:
	var lines: PackedStringArray = []
	for line in card.full_text.split(LINE, false):
		if not line.begins_with(WHEN["設置"] + SPLIT):
			lines.append(COPIED + (" " if SPLIT in line else SPLIT) + line)
	return LINE.join(lines)


## 1行の文にする(読み上げ・一覧の検索など、折り返しを自分で決める所のため)。
static func plain(text: String) -> String:
	return text.replace(FOLD, "")


## 全文を、大きさを分けて書けない所へ出す文にする。1行が1段落の「いつ:何が起こる」。
static func as_text(card: CardData) -> String:
	var lines: PackedStringArray = []
	for block: Array in paragraphs(card):
		lines.append(plain(SPLIT.join(block.filter(func(part: String) -> bool: return part != ""))))
	return SILENCED if lines.is_empty() else LINE.join(lines)


## 条件つきで持つ能力は、カードの文がその条件ごと書いているため数えない。
static func _own_keywords(unit: CardInstance) -> Array:
	var found: Array = unit.data.keywords.duplicate()
	for keyword in unit.granted_keywords:
		if not found.has(keyword):
			found.append(keyword)
	if not unit.glass_intact:
		found.erase(CardEnums.Keyword.GLASS)
	return found


static func _limits(card: CardData) -> Array:
	var found := []
	if card.cannot_attack:
		found.append(["", NO_ATTACK])
	if card.cannot_flip:
		found.append(["", NO_FLIP])
	return found


## 全文の書き方(1行が1段落の「いつ:何が起こる」)を段落に分ける。
static func _blocks(text: String) -> Array:
	var found := []
	for line in text.split(LINE, false):
		var cut := line.find(SPLIT)
		found.append(["", line] if cut < 0 else [line.left(cut), line.substr(cut + 1)])
	return found
