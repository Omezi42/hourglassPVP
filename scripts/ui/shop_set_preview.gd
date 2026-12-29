class_name ShopSetPreview
extends SandWindow
## カードの束の中身を見る窓(GameDesign.md 21章 / Architecture.md 10.8.1)。持っていないカードも全部見せる
## (デッキ編集と図鑑は隠すため、手に入れる前に確かめられる場所はここだけになる)。

const WIDE := 836.0
const COLUMNS := 6
const PORTRAIT_COLUMNS := 4
const GAP := 10.0
const PACK_TITLE := "%s 収録カード"
const PACK_NOTE := "%d / %d枚を公開中"

var _cards: Array = []
var _hidden := 0
var _note := ""
var _reader := CardReader.new()


func _init() -> void:
	super()
	wide = WIDE
	add_child(_reader)
	closed.connect(_reader.hide_now)


func open_set(set_id: String) -> void:
	_note = CardSetLibrary.count_text(set_id)
	_open(
		CardSetLibrary.display_name(set_id),
		CardSetLibrary.card_ids(set_id),
		CardSetLibrary.hidden_count(set_id)
	)


## 弾の収録カード(テーマの並び順)。
func open_pack(pack_id: String) -> void:
	var pack := PackDefinition.load_pack(pack_id)
	if pack == null:
		return
	var ids := ShopCatalog.pack_card_ids(pack)
	var planned := ShopCatalog.planned_cards(pack_id)
	_note = PACK_NOTE % [ids.size(), planned]
	_open(PACK_TITLE % pack.display_name, ids, planned - ids.size())


func _open(heading: String, ids: Array[String], hidden: int) -> void:
	title = heading
	_hidden = maxi(hidden, 0)
	_cards.clear()
	for card_id in ids:
		var card := CardLibrary.find_by_id(card_id)
		if card != null:
			_cards.append(card)
	rise()


func _fill() -> void:
	_reader.hide_now()
	say(_note, CAPTION_PX, true)
	var columns := PORTRAIT_COLUMNS if portrait else COLUMNS
	body.add_child(CardGrid.new(_cards, columns, room(), GAP, _reader, _hidden))
