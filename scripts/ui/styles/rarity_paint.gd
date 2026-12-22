class_name RarityPaint
extends RefCounted
## レアリティの見た目(GameDesign.md 9章「レアリティ」)。色と名前、在庫・図鑑の宝石、開封で使うカードの裏。
## 札の面の菱形と縁の線は `HandCardPaint` と `CardFaceArt` が描く。

## 宝石の大きさ(札の幅に対する比)。菱形の半対角。
const GEM_RATIO := 0.075
const GEM_SETTING := 1.45
## 裏の縁の光(コモン・レア・エピック・レジェンドの順)の広がりと濃さ。
const BACK_GLOW_SPREAD: Array[float] = [0.0, 1.10, 1.18, 1.30]
const BACK_GLOW_ALPHA: Array[float] = [0.0, 0.45, 0.6, 0.85]
const BACK_RAYS := 14
## 裏の縁の内側の、レアリティの線(札の幅に対する比)。
const BACK_LINE_INSET := 0.022
const BACK_LINE_WIDTH := 0.012
const BACK_LINE_CORNER := 0.03
const NAMES: Array[String] = ["コモン", "レア", "エピック", "レジェンド"]


static func color(rarity: CardEnums.Rarity) -> Color:
	match rarity:
		CardEnums.Rarity.RARE:
			return UiPalette.RARITY_RARE
		CardEnums.Rarity.EPIC:
			return UiPalette.RARITY_EPIC
		CardEnums.Rarity.LEGENDARY:
			return UiPalette.RARITY_LEGEND
		_:
			return UiPalette.RARITY_COMMON


static func rarity_name(rarity: CardEnums.Rarity) -> String:
	return NAMES[rarity]


## 弾のカードか(基本セット70枚は宝石を持たない)。
static func marked(card: CardData) -> bool:
	return card != null and not card.set_id.is_empty()


## 真鍮で嵌めた菱形の宝石。`half` は菱形の半対角。
static func gem(
	ci: RID, center: Vector2, half: float, rarity: CardEnums.Rarity, tint := Color.WHITE
) -> void:
	var hue := color(rarity)
	var setting := half * GEM_SETTING
	UiKit.fill(
		ci, diamond(center + Vector2(0, setting * 0.12), setting * 1.08), Color(Color.BLACK, 0.45)
	)
	UiKit.vgrad(
		ci,
		diamond(center, setting),
		[
			[0.0, UiPalette.GOLD_HI * tint],
			[0.5, UiPalette.BRASS * tint],
			[1.0, UiPalette.BRASS_DEEP * tint]
		]
	)
	UiKit.vgrad(
		ci,
		diamond(center, half),
		[
			[0.0, hue.lerp(Color.WHITE, 0.55) * tint],
			[0.5, hue * tint],
			[1.0, hue.darkened(0.45) * tint]
		]
	)
	UiKit.fill(
		ci,
		PackedVector2Array(
			[center + Vector2(0, -half), center + Vector2(half * 0.5, -half * 0.1), center]
		),
		Color(Color.WHITE, 0.35 * tint.a)
	)


static func diamond(center: Vector2, half: float) -> PackedVector2Array:
	return PackedVector2Array(
		[
			center + Vector2(0, -half),
			center + Vector2(half * 0.78, 0),
			center + Vector2(0, half),
			center + Vector2(-half * 0.78, 0)
		]
	)


## 開封で使うカードの裏(`CardFaceArt` の夜の札)。`lit` は縁の光の強さ(0〜1)、`pixels` は画面に出る幅。
static func card_back(
	ci: RID, rect: Rect2, rarity: CardEnums.Rarity, pixels: float, lit := 1.0, tint := Color.WHITE
) -> void:
	var hue := color(rarity)
	var spread: float = BACK_GLOW_SPREAD[rarity]
	if spread > 0.0 and lit > 0.0:
		if rarity == CardEnums.Rarity.LEGENDARY:
			_rays(ci, rect, hue, lit * tint.a)
		UiKit.glow(
			ci,
			rect.get_center(),
			rect.size * 0.5 * spread,
			Color(hue, float(BACK_GLOW_ALPHA[rarity]) * lit * tint.a)
		)
	var back := CardFaceArt.back_picture(rect.size, pixels)
	RenderingServer.canvas_item_add_texture_rect(
		ci, CardFaceArt.picture_rect(rect), back.get_rid(), false, tint
	)
	if rarity == CardEnums.Rarity.COMMON:
		return
	var inset := rect.size.x * BACK_LINE_INSET
	var line := UiKit.rr(rect.grow(-inset), rect.size.x * BACK_LINE_CORNER)
	UiKit.stroke(ci, line, Color(hue * tint, tint.a * lit), rect.size.x * BACK_LINE_WIDTH)


## レジェンドの裏から外へ出る光の筋。
static func _rays(ci: RID, rect: Rect2, hue: Color, alpha: float) -> void:
	var center := rect.get_center()
	var reach := rect.size.length() * 0.78
	var near := rect.size.length() * 0.38
	for i in BACK_RAYS:
		var angle := TAU * i / BACK_RAYS
		var dir := Vector2(cos(angle), sin(angle))
		var side := Vector2(-dir.y, dir.x) * rect.size.x * 0.05
		UiKit.fill(
			ci,
			PackedVector2Array(
				[center + dir * near - side, center + dir * reach, center + dir * near + side]
			),
			Color(hue, 0.35 * alpha)
		)
