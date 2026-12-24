class_name PlaymatLibrary
extends RefCounted
## プレイマットの定義(GameDesign.md 9章・21章)。対局中の砂へ敷く布で、見た目だけを変える。
## `UserProfileLibrary` と同じく、Autoload を使わず static のみで持つ。
##
## **画像ではなくコード描画で作る**(`SandMat`)。1件が持つのは
## 布の地・帯・糸の色と模様の種類だけで、**種類を足しても配布物が増えない**。
##
## **布の地は明るく保つ。**自分の駒の名前と一言は濃い字で、この上に乗る(GameDesign.md 9章)。
## 相手の側では `CardMatchStage.FOE_CLOTH` を掛けて暗くし、白い字を乗せる。

## 模様の種類。**描き方はこの enum の数だけ**にして、種類ごとに描画を書き起こさない。
enum Weave {
	## 砂紋。中央から広がる弧。
	RIPPLE,
	## 織り。斜めの格子。
	LATTICE,
	## 石畳。段ごとに半分ずらした矩形。
	MASONRY,
	## 星図。散らした点と、それを結ぶ細い線。
	STARS,
	## 唐草。左右対称に巻いた蔓。
	SCROLL,
}

## 既定は「なし」。何も敷かず、砂丘がそのまま見える(GameDesign.md 9章)。
## 「無地の布」ではなく「布そのものが無い」ため、`SandMat` がこの id を弾いて何も描かない。
const NONE_ID := "none"
const DEFAULT_ID := NONE_ID
## CPU戦で相手側へ敷くマット。プレイヤーが買えるものとは別に持つ。
const CPU_ID := "workshop"

## 価格の段(GameDesign.md 21章)。**桁で分ける**。
const PRICE_STANDARD := 1500
const PRICE_DELUXE := 3000

## 1件 = 地 / 帯 / 糸 / 模様 / 隅飾りの有無。
## `price` が 0 のものは売り物ではない(既定のマットとCPU用)。
const MATS: Dictionary = {
	"none":
	{
		"name": "なし",
		"cloth": Color(0, 0, 0),
		"border": Color(0, 0, 0),
		"thread": Color(0, 0, 0),
		"weave": Weave.RIPPLE,
		"corners": false,
		"price": 0,
	},
	"sand_sea":
	{
		"name": "砂の海",
		"cloth": Color(0.80, 0.66, 0.46),
		"border": Color(0.36, 0.22, 0.14),
		"thread": Color(0.97, 0.88, 0.68),
		"weave": Weave.RIPPLE,
		"corners": false,
		"price": PRICE_STANDARD,
	},
	"workshop":
	{
		"name": "工房の帆布",
		"cloth": Color(0.74, 0.67, 0.55),
		"border": Color(0.33, 0.25, 0.20),
		"thread": Color(0.93, 0.87, 0.74),
		"weave": Weave.LATTICE,
		"corners": false,
		"price": 0,
	},
	"indigo":
	{
		"name": "藍染の織",
		"cloth": Color(0.55, 0.64, 0.80),
		"border": Color(0.13, 0.19, 0.40),
		"thread": Color(0.92, 0.95, 1.0),
		"weave": Weave.LATTICE,
		"corners": false,
		"price": PRICE_STANDARD,
	},
	"stone":
	{
		"name": "石畳",
		"cloth": Color(0.68, 0.67, 0.65),
		"border": Color(0.27, 0.26, 0.29),
		"thread": Color(0.90, 0.89, 0.86),
		"weave": Weave.MASONRY,
		"corners": false,
		"price": PRICE_STANDARD,
	},
	"moss":
	{
		"name": "苔庭",
		"cloth": Color(0.60, 0.69, 0.47),
		"border": Color(0.17, 0.27, 0.17),
		"thread": Color(0.87, 0.93, 0.70),
		"weave": Weave.RIPPLE,
		"corners": false,
		"price": PRICE_STANDARD,
	},
	"star_chart":
	{
		"name": "星図の天鵞絨",
		"cloth": Color(0.67, 0.62, 0.86),
		"border": Color(0.14, 0.10, 0.30),
		"thread": Color(1.0, 0.89, 0.56),
		"weave": Weave.STARS,
		"corners": true,
		"price": PRICE_DELUXE,
	},
	"royal":
	{
		"name": "王庭の唐草",
		"cloth": Color(0.86, 0.60, 0.52),
		"border": Color(0.33, 0.07, 0.11),
		"thread": Color(1.0, 0.83, 0.46),
		"weave": Weave.SCROLL,
		"corners": true,
		"price": PRICE_DELUXE,
	},
}


static func get_mat(mat_id: String) -> Dictionary:
	return MATS.get(mat_id, MATS[DEFAULT_ID])


static func display_name(mat_id: String) -> String:
	return String(get_mat(mat_id)["name"])


static func price(mat_id: String) -> int:
	return int(get_mat(mat_id).get("price", 0))


static func has(mat_id: String) -> bool:
	return MATS.has(mat_id)


## ショップへ並ぶもの(GameDesign.md 21章)。**値の付いているものだけ**。
## 既定のマットとCPU用は初期解放/非売品なので、規則そのもので外れる。
static func purchasable_ids() -> Array[String]:
	var ids: Array[String] = []
	for mat_id in MATS:
		if int(MATS[mat_id].get("price", 0)) > 0:
			ids.append(String(mat_id))
	return ids
