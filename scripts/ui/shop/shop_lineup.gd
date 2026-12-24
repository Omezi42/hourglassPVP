class_name ShopLineup
extends SandTap
## 弾の収録カード(GameDesign.md 21章「パック」)。砂に、その弾の砂時計が並ぶ。持っていないものは埋もれた姿。
## どこを押しても、収録カードの窓が開く。

const TITLE := "収録カード"
const OWNED := "%d/%d種を持っています"
const OWNED_SHORT := "%d/%d種"
const POSE := "shop"

const AREA := Rect2(0.0, 572.0, 1280.0, 148.0)
const TITLE_AT := Vector2(56.0, 636.0)
const TITLE_PX := 30
const OWNED_AT := Vector2(56.0, 666.0)
const OWNED_PX := 16
const COUNT := 14
const FIRST := Vector2(388.0, 676.0)
const PITCH := 63.5
const TALL := 84.0

const PORTRAIT_AREA := Rect2(0.0, 1076.0, 720.0, 204.0)
const PORTRAIT_TITLE_AT := Vector2(40.0, 1124.0)
const PORTRAIT_TITLE_PX := 38
const PORTRAIT_OWNED_AT := Vector2(256.0, 1122.0)
const PORTRAIT_OWNED_PX := 26
const PORTRAIT_ARROW_AT := Vector2(676.0, 1110.0)
const PORTRAIT_COUNT := 7
const PORTRAIT_FIRST := Vector2(70.0, 1238.0)
const PORTRAIT_PITCH := 97.0
const PORTRAIT_TALL := 92.0

const ARROW := Vector2(18.0, -10.0)
const ARROW_HALF := 8.0
const PORTRAIT_ARROW_HALF := 11.0
## 触れると、印が右へ寄る。
const ARROW_PUSH := 5.0
## 1つごとに足元をずらして、並びを一直線にしない。
const JIG: Array[float] = [0.0, 7.0, -4.0, 5.0, -2.0]
const STAGGER := 0.02

var _pack: PackDefinition
var _portrait := false
var _owned := Vector2i.ZERO
var _pieces: Array[AlmanacPiece] = []


## `moving` のとき、並びは砂から順に立ち上がる。
func show_pack(pack: PackDefinition, portrait: bool, moving: bool) -> void:
	_pack = pack
	_portrait = portrait
	var area := PORTRAIT_AREA if portrait else AREA
	position = area.position
	size = area.size
	for piece in _pieces:
		piece.queue_free()
	_pieces.clear()
	var cards: Array[CardData] = []
	for id in ShopCatalog.pack_card_ids(pack):
		cards.append(CardLibrary.find_by_id(id))
	var kinds := cards.filter(_has).size()
	_owned = Vector2i(kinds, ShopCatalog.planned_cards(pack.id))
	var count := mini(PORTRAIT_COUNT if portrait else COUNT, cards.size())
	var shown := picks(cards, count)
	for i in shown.size():
		_stand(shown[i], i, moving)
	queue_redraw()


## 並べて見せるカード。絵のある砂時計を、レアリティの高いほうから。並び順は、同じ色が続かないよう混ぜる。
static func picks(cards: Array[CardData], count: int) -> Array[CardData]:
	var sorted := cards.duplicate()
	sorted.sort_custom(
		func(a: CardData, b: CardData) -> bool:
			var drawn := HourglassForms.has_vessel(a.art_key())
			if drawn != HourglassForms.has_vessel(b.art_key()):
				return drawn
			if a.is_spell != b.is_spell:
				return b.is_spell
			if a.rarity != b.rarity:
				return a.rarity > b.rarity
			return a.id < b.id
	)
	var made: Array[CardData] = []
	made.assign(sorted.slice(0, count))
	made.sort_custom(func(a: CardData, b: CardData) -> bool: return a.id.hash() < b.id.hash())
	return made


func _stand(card: CardData, i: int, moving: bool) -> void:
	var piece := AlmanacPiece.new()
	piece.bare = true
	var tall := PORTRAIT_TALL if _portrait else TALL
	var pitch := PORTRAIT_PITCH if _portrait else PITCH
	var foot := PORTRAIT_FIRST if _portrait else FIRST
	foot += Vector2(i * pitch, JIG[i % JIG.size()])
	add_child(piece)
	piece.fit(Vector2(pitch, tall * AlmanacPiece.ROOM_ABOVE), tall, 0, 0.0)
	piece.show_card(card, 0, not _has(card))
	piece.mouse_filter = Control.MOUSE_FILTER_IGNORE
	piece.settle(foot - piece.foot() - position)
	piece.sit(SandLand.ground_of(POSE), foot)
	if moving:
		piece.stand_up(i * STAGGER)
	_pieces.append(piece)


static func _has(card: CardData) -> bool:
	return AccountService.card_count(card.id) > 0


func _draw() -> void:
	if _pack == null:
		return
	var palette := SandPalette.today()
	var push := Vector2(ARROW_PUSH * _hover * (1.0 - _press), 0.0)
	if _portrait:
		var title_at := PORTRAIT_TITLE_AT - position
		SandText.title(self, TITLE, title_at, PORTRAIT_TITLE_PX, palette.ink)
		var words := OWNED_SHORT % [_owned.x, _owned.y]
		SandText.line(
			self, words, PORTRAIT_OWNED_AT - position, PORTRAIT_OWNED_PX, palette.ink_soft
		)
		var arrow := PORTRAIT_ARROW_AT - position + push
		SandText.chevron(self, arrow, PORTRAIT_ARROW_HALF, palette.ink)
		return
	var at := TITLE_AT - position
	var wide := SandText.title(self, TITLE, at, TITLE_PX, palette.ink)
	SandText.chevron(self, at + Vector2(wide, 0.0) + ARROW + push, ARROW_HALF, palette.ink)
	var owned := OWNED % [_owned.x, _owned.y]
	SandText.line(self, owned, OWNED_AT - position, OWNED_PX, palette.ink_soft)
