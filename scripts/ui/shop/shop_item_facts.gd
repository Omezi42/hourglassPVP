class_name ShopItemFacts
extends Control
## 選んだ品の名前・説明・価格・購入後の残高(GameDesign.md 21章)。**足りないときも赤で書かない。**

const AFTER := "購入後の残高 %s"
const SHORT := "あと%s足りません"

const NAME_AT := Vector2(440.0, 156.0)
const NAME_PX := 48
const DETAIL_AT := Vector2(442.0, 194.0)
const DETAIL_PX := 17
## 価格と残高は右端へそろえる。
const PRICE_AT := Vector2(1224.0, 156.0)
const PRICE_PX := 40
const UNIT_PX := 17
const UNIT_GAP := 8.0
const AFTER_DROP := 38.0
const AFTER_PX := 16

const PORTRAIT_NAME_AT := Vector2(36.0, 236.0)
const PORTRAIT_NAME_PX := 52
const PORTRAIT_DETAIL_AT := Vector2(38.0, 280.0)
const PORTRAIT_DETAIL_PX := 24
const PORTRAIT_PRICE_AT := Vector2(684.0, 236.0)
const PORTRAIT_PRICE_PX := 44
const PORTRAIT_UNIT_PX := 22
const PORTRAIT_AFTER_DROP := 44.0
const PORTRAIT_AFTER_PX := 22

var _kind := ShopCatalog.Kind.ICON
var _id := ""
var _portrait := false


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func show_item(kind: ShopCatalog.Kind, id: String, portrait: bool) -> void:
	_kind = kind
	_id = id
	_portrait = portrait
	queue_redraw()


func _draw() -> void:
	if _id.is_empty():
		return
	var palette := SandPalette.today()
	var name_at := PORTRAIT_NAME_AT if _portrait else NAME_AT
	var name_px := PORTRAIT_NAME_PX if _portrait else NAME_PX
	SandText.title(self, ShopCatalog.item_name(_kind, _id), name_at, name_px, palette.text)
	var detail_at := PORTRAIT_DETAIL_AT if _portrait else DETAIL_AT
	var detail_px := PORTRAIT_DETAIL_PX if _portrait else DETAIL_PX
	SandText.line(self, ShopCatalog.item_detail(_kind, _id), detail_at, detail_px, palette.soft)
	if not AccountService.owns(_kind, _id):
		_draw_price(palette)


func _draw_price(palette: SandPalette) -> void:
	var cost := ShopCatalog.price(_kind, _id)
	var left := AccountService.currency() - cost
	var amount := CurrencyRules.amount_text(cost)
	var px := PORTRAIT_PRICE_PX if _portrait else PRICE_PX
	var unit_px := PORTRAIT_UNIT_PX if _portrait else UNIT_PX
	var wide := SandText.width_of(amount, px)
	var unit := SandText.width_of(CurrencyRules.CURRENCY_NAME, unit_px)
	var right := PORTRAIT_PRICE_AT if _portrait else PRICE_AT
	var at := right - Vector2(wide + UNIT_GAP + unit, 0.0)
	SandText.line(self, amount, at, px, palette.accent)
	var unit_at := at + Vector2(wide + UNIT_GAP, 0.0)
	SandText.line(self, CurrencyRules.CURRENCY_NAME, unit_at, unit_px, palette.soft)
	var words := AFTER % CurrencyRules.amount_text(left)
	if left < 0:
		words = SHORT % CurrencyRules.amount_text(-left)
	var after_at := right + Vector2(0.0, PORTRAIT_AFTER_DROP if _portrait else AFTER_DROP)
	var after_px := PORTRAIT_AFTER_PX if _portrait else AFTER_PX
	SandText.line(self, words, after_at, after_px, palette.soft, HORIZONTAL_ALIGNMENT_RIGHT)
