class_name AlmanacGroups
extends RefCounted
## 砂時計図鑑の「テーマ順」(GameDesign.md 9章)。カードをテーマ(`CardData.set_id`)ごとに束ね、
## 基本セット → `CardSetLibrary.ORDERED_IDS` の順に並べる。見出しの「所持 n / m」もここで数える。

const BASE_NAME := "基本セット"
const OWNED_FORMAT := "所持 %d / %d"


## `{"set_id", "name", "cards"}` の並び。カードの無いテーマは出さない。束の中はプールへ加えた順。
static func by_theme(cards: Array[CardData]) -> Array[Dictionary]:
	var buckets := {}
	for card in cards:
		if not buckets.has(card.set_id):
			buckets[card.set_id] = [] as Array[CardData]
		(buckets[card.set_id] as Array[CardData]).append(card)
	var order: Array[String] = [""]
	order.append_array(CardSetLibrary.ORDERED_IDS)
	var groups: Array[Dictionary] = []
	for set_id in order:
		if not buckets.has(set_id):
			continue
		var members: Array[CardData] = buckets[set_id]
		members.sort_custom(
			func(a: CardData, b: CardData) -> bool: return a.pool_index < b.pool_index
		)
		groups.append({"set_id": set_id, "name": theme_name(set_id), "cards": members})
	return groups


static func theme_name(set_id: String) -> String:
	return BASE_NAME if set_id.is_empty() else CardSetLibrary.display_name(set_id)


## 束のうち `copies_of` が1枚以上を返すカードの種類数。
static func owned_kinds(cards: Array[CardData], copies_of: Callable) -> int:
	var owned := 0
	for card in cards:
		if int(copies_of.call(card)) > 0:
			owned += 1
	return owned


static func owned_text(owned: int, total: int) -> String:
	return OWNED_FORMAT % [owned, total]
