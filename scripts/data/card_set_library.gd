class_name CardSetLibrary
extends RefCounted
## 基本セット以後に追加するカードの「カードセット」定義(GameDesign.md 8章・21章)。
## `EmoteLibrary` と同じくstaticのみで持つ。
##
## **`price == 0` はショップで売らないという印**(GameDesign.md 8章「買い切り以外の
## 追加手段も検討してよい」)。ソロモード(27章)のようにステージクリアで解放するセットは、
## ここへ登録したうえで `ShopCatalog` 側が `price > 0` のものだけを品目に並べる。
##
## **`planned_count` は段階公開の予定枚数**(GameDesign.md 21章)。`card_ids` には公開済みの
## カードだけを書き、毎日のビルドで1枚ずつ末尾へ足す。出そろったセットには書かない。

## **ソロモードの3枚(GameDesign.md 27章)は、1つの3枚セットではなく1枚ずつの
## セットに分ける。**節目ごとに別々のカードを渡すため、まとめて1セットにすると
## 1つの節目で3枚とも渡ってしまう。条件(`SoloRewards.MILESTONES`)を変えたら案内文も変える。
const SETS: Dictionary = {
	"solo_chime":
	{
		"id": "solo_chime",
		"display_name": "チャイム(ソロモード)",
		"description": "関門を2つ越えると手に入る。ショップでは売らない。",
		"card_ids": ["chime"],
		"price": 0,
	},
	"solo_ward":
	{
		"id": "solo_ward",
		"display_name": "ウォード(ソロモード)",
		"description": "関門を4つ越えると手に入る。ショップでは売らない。",
		"card_ids": ["ward"],
		"price": 0,
	},
	"solo_goad":
	{
		"id": "solo_goad",
		"display_name": "揺さぶりの一手(ソロモード)",
		"description": "主を1体倒すと手に入る。ショップでは売らない。",
		"card_ids": ["goad"],
		"price": 0,
	},
	## お知らせのプレゼント(GameDesign.md 33章)で配る1枚。ソロモードのカードと同じく1枚ずつ別のセットにする。
	"gift_present":
	{
		"id": "gift_present",
		"display_name": "プレゼント(配布)",
		"description": "お知らせのプレゼントで手に入る。ショップでは売らない。",
		"card_ids": ["present"],
		"price": 0,
	},
	"gift_sheep":
	{
		"id": "gift_sheep",
		"display_name": "シープ(配布)",
		"description": "お知らせのプレゼントで手に入る。ショップでは売らない。",
		"card_ids": ["sheep"],
		"price": 0,
	},
	## 基本セット以後初のショップ販売カードセット(GameDesign.md 8章)。
	## 「総量(体力+攻撃力)がちょうど5」を条件に発動するコンボ系5枚。
	"combo_five":
	{
		"id": "combo_five",
		"display_name": "五砂の刻",
		"description": "砂がちょうど5粒になった一瞬に懸けるコンボ系5枚",
		"card_ids": ["middle", "phase", "key", "cycle", "crest", "quintet"],
		"price": 500,
	},
	## 2番目のカードセット(GameDesign.md 8章)。「時を止める・巻き戻す」枠で、
	## 老いない駒・砂を上へ戻す・回復・条件付き除去を足してコントロールデッキを成立させる。
	"still_time":
	{
		"id": "still_time",
		"display_name": "静止の刻",
		"description": "時を止めて砂を巻き戻す長期戦の9枚",
		"card_ids":
		[
			"freeze",
			"oasis",
			"spring",
			"anvil",
			"chronos",
			"clocktower",
			"rewind",
			"stasis",
			"verdict",
			"zero_hour",
		],
		"price": 900,
	},
	## 3番目のカードセット(GameDesign.md 8章)。「砕けた砂は墓地に積もって次の糧になる」枠で、
	## 味方の破壊への反応・自壊の手段・墓地を読む効果を足し、駒の死を資源にするデッキを成立させる。
	"grave_sand":
	{
		"id": "grave_sand",
		"display_name": "遺砂の刻",
		"description": "砕けた砂を墓地から呼び戻して力に変える7枚",
		"card_ids": ["drift", "moss", "vigil", "relic", "cairn", "burial", "awaken", "necropolis"],
		"price": 700,
	},
	## 4番目のカードセット(GameDesign.md 8章)。「1つの反転が次の反転を呼ぶ」枠で、反転を軸にした
	## デッキを成立させる。最初の段階公開セット(21章)で、毎日1枚ずつ `card_ids` へ足す。
	"echo_time":
	{
		"id": "echo_time",
		"display_name": "反響の刻",
		"description": "1つの反転が次の反転を呼ぶ8枚",
		"card_ids":
		[
			"reverb",
			"delay",
			"repeat",
			"resonance",
			"encore",
			"chorus",
			"crescendo",
			"canon",
			"maestro",
		],
		"price": 800,
	},
	## 5番目のカードセット(GameDesign.md 8章)。後手が勝ちにくい理由を1つずつ見つけて補う枠。
	## 段階公開(21章)で、毎日1枚ずつ `card_ids` へ足す。
	"chase_sand":
	{
		"id": "chase_sand",
		"display_name": "追砂の刻",
		"description": "先に動いた相手へ細かな一手で追いつく10枚",
		"card_ids":
		[
			"sling",
			"pelt",
			"bola",
			"nibble",
			"block",
			"vault",
			"hive",
			"relief",
			"collapse",
			"march",
			"equalizer",
		],
		"price": 1000,
	},
	## 6番目のカードセット(GameDesign.md 8章)。軽い駒を並べて引き続けるデッキを咎める5枚。段階公開はしない。
	"sweep_sand":
	{
		"id": "sweep_sand",
		"display_name": "薙砂の刻",
		"description": "押し寄せる砂の群れを薙ぎ払う5枚",
		"card_ids": ["gale", "grit_rain", "bypass", "hound", "colossus", "hurricane"],
		"price": 600,
	},
	## 7番目のカードセット(GameDesign.md 8章)。「砂を詠むたびに力が積もる」枠で、砂術を軸にしたデッキを成立させる。
	## 段階公開(21章)で、毎日1枚ずつ `card_ids` へ足す。
	"chant_sand":
	{
		"id": "chant_sand",
		"display_name": "詠砂の刻",
		"description": "砂術を詠むたびに力が積もる8枚",
		"card_ids":
		[
			"scribe",
			"divine",
			"chant",
			"archive",
			"warden",
			"recite",
			"sage",
			"grimoire",
			"oracle",
		],
		"price": 800,
	},
	## 第1弾のどのテーマにも属さないレジェンド(GameDesign.md 8章)。パックからだけ出る。
	"first_extra":
	{
		"id": "first_extra",
		"display_name": "テーマ外",
		"description": "第1弾のどのテーマにも属さないレジェンド",
		"card_ids": ["aeon"],
		"price": 0,
	},
	## 第2弾「前借りの弾」の最初のテーマ(GameDesign.md 8章)。追い詰められた器ほど強く鳴る枠で、劣勢から盤面を返すデッキを成立させる。
	## 第2弾のパックができるまではパック・ショップへ並べない。
	"back_water":
	{
		"id": "back_water",
		"display_name": "背水の刻",
		"description": "追い詰められた器ほど強く鳴る9枚",
		"card_ids":
		[
			"parry",
			"wick",
			"rage",
			"hold",
			"backwater",
			"ember",
			"bastion",
			"libra",
			"last_hour",
		],
		"price": 0,
	},
	## 第2弾「前借りの弾」の2つ目のテーマ(GameDesign.md 8章)。燃え尽きる前に駆ける枠で、アグロを更新する。
	"blaze_sand":
	{
		"id": "blaze_sand",
		"display_name": "烈砂の刻",
		"description": "燃え尽きる前に駆ける9枚",
		"card_ids":
		[
			"torch",
			"tailwind",
			"blaze",
			"spark",
			"warcry",
			"flare",
			"chaser",
			"stampede",
			"ignis",
		],
		"price": 0,
	},
	## 第2弾「前借りの弾」の3つ目のテーマ(GameDesign.md 8章)。鐘を早く鳴らして刻を進める枠で、マナ加速を成立させる。
	"early_bell":
	{
		"id": "early_bell",
		"display_name": "早鐘の刻",
		"description": "鐘を早く鳴らして刻を進める10枚",
		"card_ids":
		[
			"bell",
			"gong",
			"boiler",
			"fastforward",
			"borrow",
			"carillon",
			"alarm",
			"sunrise",
			"dawn",
			"clockwork",
		],
		"price": 0,
	},
	## 第2弾「前借りの弾」の4つ目のテーマ(GameDesign.md 8章)。落ちきる時が決まった器の枠で、砕けること自体を武器にする大型の時限デッキを成立させる。
	"fuse_sand":
	{
		"id": "fuse_sand",
		"display_name": "導火の刻",
		"description": "落ちきる時が決まった器の10枚",
		"card_ids":
		[
			"fuse",
			"deadline",
			"candle",
			"wire",
			"timebomb",
			"meteor",
			"fuseline",
			"nova",
			"countdown",
			"epicenter",
		],
		"price": 0,
	},
	## 第2弾「前借りの弾」の5つ目のテーマ(GameDesign.md 8章)。まだ来ない刻(山札)を先に見る枠で、墓地を加速するデッキと山札の一番上を使うデッキを成立させる。
	"foresight_sand":
	{
		"id": "foresight_sand",
		"display_name": "先触の刻",
		"description": "まだ来ない刻を先に見る10枚",
		"card_ids":
		[
			"shaft",
			"scope",
			"omen",
			"rune",
			"foresight",
			"digger",
			"horoscope",
			"prophecy",
			"sibyl",
			"vision",
		],
		"price": 0,
	},
	## 第2弾「前借りの弾」の6つ目のテーマ(GameDesign.md 8章)。残った砂を全部注ぐ枠で、マナを余らせない中速デッキを成立させる。
	"pour_sand":
	{
		"id": "pour_sand",
		"display_name": "注砂の刻",
		"description": "残った砂を全部注ぐ10枚",
		"card_ids":
		[
			"cask",
			"pour",
			"decanter",
			"ladle",
			"fountain",
			"overflow",
			"reservoir",
			"amphora",
			"deluge",
			"sluice",
		],
		"price": 0,
	},
	## 第2弾のどのテーマにも属さないレジェンド(GameDesign.md 8章)。パックからだけ出る。
	"second_extra":
	{
		"id": "second_extra",
		"display_name": "テーマ外",
		"description": "第2弾のどのテーマにも属さないレジェンド",
		"card_ids": ["terminus", "promise"],
		"price": 0,
	},
	## 第3弾「奪砂の弾」の最初のテーマ(GameDesign.md 8章)。相手の器から砂を抜く枠で、相手を削りながら自分を育てる中速デッキを成立させる。
	"draw_sand":
	{
		"id": "draw_sand",
		"display_name": "汲砂の刻",
		"description": "相手の器から砂を抜く10枚",
		"card_ids":
		[
			"drawup",
			"leech",
			"pump",
			"bucket",
			"siphon",
			"drain",
			"sandtheft",
			"barter",
			"aquifer",
			"maelstrom",
		],
		"price": 0,
	},
	## 第3弾「奪砂の弾」の2つ目のテーマ(GameDesign.md 8章)。相手の駒を奪い、自分の戦力に変える。
	"turncoat":
	{
		"id": "turncoat",
		"display_name": "寝返りの刻",
		"description": "相手の駒を連れ去る9枚",
		"card_ids":
		[
			"infight",
			"charm",
			"whistle",
			"defect",
			"lure_sand",
			"lure",
			"marionette",
			"traitor",
			"piper",
		],
		"price": 0,
	},
	## 第3弾「奪砂の弾」の3つ目のテーマ(GameDesign.md 8章)。相手の駒の形や効果を写して戦う。
	"mirror_sand":
	{
		"id": "mirror_sand",
		"display_name": "写し身の刻",
		"description": "器の形を写す10枚",
		"card_ids":
		[
			"copysand",
			"mask",
			"portrait",
			"doll",
			"mimic",
			"sanddoll",
			"twins",
			"parallel",
			"shade",
			"doppel",
		],
		"price": 0,
	},
	## 第3弾「奪砂の弾」の4つ目のテーマ(GameDesign.md 8章)。砂の流れを止め、重い相手に答える。
	"seal_sand":
	{
		"id": "seal_sand",
		"display_name": "封じの刻",
		"description": "砂の流れを止める10枚",
		"card_ids":
		[
			"stasis_hold",
			"chain",
			"frost",
			"seal_flip",
			"toll",
			"cage",
			"amber",
			"timelock",
			"shatter_still",
			"jailer",
		],
		"price": 0,
	},
	## 第3弾「奪砂の弾」の5つ目のテーマ(GameDesign.md 8章)。一対一で器を割る。
	"duel_sand":
	{
		"id": "duel_sand",
		"display_name": "決闘の刻",
		"description": "一対一で器を割る10枚",
		"card_ids":
		[
			"duel",
			"duelist",
			"fencer",
			"squire",
			"gladiator",
			"knight",
			"gauntlet",
			"deathmatch",
			"veteran",
			"champion",
		],
		"price": 0,
	},
	## 第3弾「奪砂の弾」の6つ目のテーマ(GameDesign.md 8章)。相手の未来を覗く枠で、相手のカードを使って戦うデッキを成立させる。
	"peek_sand":
	{
		"id": "peek_sand",
		"display_name": "盗み見の刻",
		"description": "相手の未来を覗く9枚",
		"card_ids":
		[
			"pickpocket",
			"watchman",
			"spy",
			"gossip",
			"thief",
			"forger",
			"scout",
			"dreameater",
			"phantom",
		],
		"price": 0,
	},
	## 第3弾のどのテーマにも属さないレジェンド(GameDesign.md 8章)。パックからだけ出る。
	"third_extra":
	{
		"id": "third_extra",
		"display_name": "テーマ外",
		"description": "第3弾のどのテーマにも属さないレジェンド",
		"card_ids": ["mirage", "janus"],
		"price": 0,
	},
}

const ORDERED_IDS: Array[String] = [
	"solo_chime",
	"solo_ward",
	"solo_goad",
	"gift_present",
	"gift_sheep",
	"combo_five",
	"still_time",
	"grave_sand",
	"echo_time",
	"chase_sand",
	"sweep_sand",
	"chant_sand",
	"first_extra",
	"back_water",
	"blaze_sand",
	"early_bell",
	"fuse_sand",
	"foresight_sand",
	"pour_sand",
	"second_extra",
	"draw_sand",
	"turncoat",
	"mirror_sand",
	"seal_sand",
	"duel_sand",
	"peek_sand",
	"third_extra",
]


static func has_set(set_id: String) -> bool:
	return SETS.has(set_id)


static func display_name(set_id: String) -> String:
	return str(SETS.get(set_id, {}).get("display_name", ""))


static func description(set_id: String) -> String:
	return str(SETS.get(set_id, {}).get("description", ""))


static func card_ids(set_id: String) -> Array[String]:
	var found: Array[String] = []
	for id in SETS.get(set_id, {}).get("card_ids", []):
		found.append(str(id))
	return found


## 予定枚数(GameDesign.md 21章「段階公開」)。`planned_count` が無いセットは出そろっている。
static func planned_count(set_id: String) -> int:
	var listed := card_ids(set_id).size()
	return maxi(int(SETS.get(set_id, {}).get("planned_count", listed)), listed)


## まだ公開していない枚数。0なら通常のセットと同じに見せる。
static func hidden_count(set_id: String) -> int:
	return planned_count(set_id) - card_ids(set_id).size()


## 品の名前やタイトルへ添える枚数。公開中は「n / m 枚公開中」。
static func count_text(set_id: String) -> String:
	if hidden_count(set_id) > 0:
		return "%d / %d 枚公開中" % [card_ids(set_id).size(), planned_count(set_id)]
	return "%d枚" % card_ids(set_id).size()


## 0はショップで売らないセット(GameDesign.md 8章)。
static func price(set_id: String) -> int:
	return int(SETS.get(set_id, {}).get("price", 0))


## ショップに並べる、購入できるセットだけ(GameDesign.md 21章)。
static func purchasable_ids() -> Array[String]:
	var found: Array[String] = []
	for id in ORDERED_IDS:
		if price(id) > 0:
			found.append(id)
	return found
