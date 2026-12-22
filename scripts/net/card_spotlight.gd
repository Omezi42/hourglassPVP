class_name CardSpotlight
extends RefCounted
## その日のカードスポットライト(GameDesign.md 9章・26章 / Architecture.md 10.14節)。
## 1枚を選んで書くのは正午の `announceCardSpotlight` だけで、ゲームは読むだけ。日の区切りは `SpotlightMemory`。

const DOC_PATH := "public_stats/card_spotlight"


## その日の1枚。読めない・砂術・絵が無いときは null(呼び手はサンドのままにする)。
static func fetch(client: FirestoreClient) -> CardData:
	if client == null or not await NetSession.sign_in():
		return null
	var fields: Dictionary = await client.get_document(DOC_PATH)
	return card_from_id(String(fields.get("card_id", "")))


static func card_from_id(card_id: String) -> CardData:
	var card := CardLibrary.find_by_id(card_id)
	if card == null or card.is_spell or not HourglassForms.has_vessel(card.art_key()):
		return null
	return card
