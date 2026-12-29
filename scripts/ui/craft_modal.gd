class_name CraftModal
extends SandWindow
## 砂粒でカードを1枚生成する窓(GameDesign.md 15章「砂粒」)。デッキ編集の錠前の札と、図鑑から開く。

signal crafted(card: CardData)
signal shop_requested(set_id: String)

const WIDE := 660.0
const CARD_WIDTH := 190.0
const PORTRAIT_CARD_WIDTH := 200.0
const COLUMN_GAP := 34.0
const CRAFT := "生成する"
const COST := "砂粒 %d"
const SHORT := "砂粒があと%d足りません"
const FULL := "これ以上は持てません"
const HAVE := "持っている砂粒 %s"
const OWNED := "%d / %d枚を持っています"
const SHOP := "ショップのパックへ"
const WORKING := "生成しています"
const OFFLINE := "つながらないため、生成できません"

var _card: CardData
var _with_shop := false
var _message := ""
var _busy := false


func _init() -> void:
	super()
	wide = WIDE


## `with_shop` が真なら「ショップのパックへ」も置く(デッキ編集の錠前から)。
func open(card: CardData, with_shop := false) -> void:
	_card = card
	title = card.display_name
	_with_shop = with_shop
	_message = ""
	rise()


## 通信の途中では閉じない。
func can_leave() -> bool:
	return not _busy


## 生成できるカードか(公開済みの弾のカード)。基本セット・ソロモード限定・未公開は生成しない。
static func craftable(card: CardData) -> bool:
	if card == null or card.set_id.is_empty():
		return false
	for pack_id in ShopCatalog.pack_ids():
		if ShopCatalog.pack_card_ids(PackDefinition.load_pack(pack_id)).has(card.id):
			return true
	return false


func _fill() -> void:
	var have := AccountService.card_count(_card.id)
	var cap := CardOwnership.cap(_card)
	var cost := RarityTable.get_table().cost_of(_card.rarity)
	var dust := AccountService.sand_dust()
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", px(COLUMN_GAP))
	body.add_child(row)
	var picture := ReadCard.new(_card, px(PORTRAIT_CARD_WIDTH if portrait else CARD_WIDTH))
	row.add_child(picture)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", px(ROW_GAP))
	column.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(column)
	var broad := room() - picture.custom_minimum_size.x - px(COLUMN_GAP)
	var palette := SandPalette.today()
	var tone := RarityPaint.color(_card.rarity)
	for part: SandNote in [
		SandNote.new(RarityPaint.rarity_name(_card.rarity), px(UiPalette.T_BODY), tone, broad),
		SandNote.new(OWNED % [have, cap], px(UiPalette.T_BODY), palette.text, broad),
		SandNote.new(
			HAVE % CurrencyRules.amount_text(dust), px(UiPalette.T_BODY), palette.text, broad
		),
		SandNote.new(_message, px(UiPalette.T_BODY), palette.accent, broad),
	]:
		column.add_child(part)
	set_go(CRAFT, _on_craft, COST % cost)
	if have >= cap:
		allow_go(false, FULL)
	elif dust < cost:
		allow_go(false, SHORT % (cost - dust))
	elif _busy:
		allow_go(false, WORKING)
	if _with_shop:
		set_side(SHOP, _on_shop)


func _on_craft() -> void:
	if _busy:
		return
	_busy = true
	refill()
	var ok: bool = await NetSession.sign_in()
	var result := {"ok": false, "message": OFFLINE}
	if ok:
		var uid := NetSession.auth.uid if NetSession.auth != null else ""
		result = await PackService.craft(NetSession.client, uid, _card.id)
	_busy = false
	_message = str(result.get("message", ""))
	refill()
	if bool(result.get("ok", false)):
		crafted.emit(_card)


func _on_shop() -> void:
	close()
	shop_requested.emit(_card.set_id)
