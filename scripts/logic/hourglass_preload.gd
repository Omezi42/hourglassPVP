class_name HourglassPreload
extends RefCounted
## 対局で使う器と札の面を、対局の始め(マリガン・コイン)の間に作っておく(Architecture.md 10.19節)。
## 駒を初めて出す・札を初めて引く瞬間に作ると、そのコマが止まるため。

## 破壊・手札へ戻るときに使う、器の1枚絵の状態。
const STATES: Array[int] = [HourglassArt.State.UPRIGHT, HourglassArt.State.FALLEN]


## 先に渡したカードから作る(自分のデッキを先に渡す)。
static func request(cards: Array) -> void:
	var seen := {}
	for card: CardData in cards:
		seen[card.id] = card
	var vessels := []
	for card: CardData in seen.values():
		if not card.is_spell:
			vessels.append(card.art_key())
	var on_card := CardFaceArt.layer_step(CardView.HAND_SIZE_PX, CardView.hand_pixels())
	HourglassForms.request(vessels, on_card)
	var on_board := HourglassForms.scale_for(CardView.board_art_pixels())
	if on_board != on_card:
		HourglassForms.request(vessels, on_board)
	for card: CardData in seen.values():
		CardFaceArt.picture(
			card, CardView.HAND_SIZE_PX, CardView.hand_pixels(), StillBaker.Rank.LATER
		)
	for state in STATES:
		for art_key: String in vessels:
			HourglassArt.texture(art_key, state, StillBaker.Rank.LATER)
