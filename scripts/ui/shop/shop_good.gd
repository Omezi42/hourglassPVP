class_name ShopGood
extends GoodPiece
## 砂に並ぶ品1つ(GameDesign.md 21章)。品の絵と、価格(持っていれば「所持済み」)。名前は選ぶと空に出る。
## 買えない品だけを暗くする。

const OWNED := "所持済み"
const PRICE := "%s%s"
const DIM := 0.5


func fit(p_size: Vector2, picture: Vector2, px: int) -> void:
	super(p_size, picture, px)
	refresh()


## 持っているか・買えるかを読み直す。
func refresh() -> void:
	var owned := AccountService.owns(kind, id)
	var price := ShopCatalog.price(kind, id)
	caption = OWNED
	if not owned:
		caption = PRICE % [CurrencyRules.amount_text(price), CurrencyRules.CURRENCY_NAME]
	var short := AccountService.currency() < price and not owned
	_body.modulate = Color.WHITE
	if short:
		_body.modulate = SandPalette.today().far_shade.lerp(Color.WHITE, DIM)
