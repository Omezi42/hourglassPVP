class_name CardPresetDecks
extends RefCounted
## 構築せずに遊べる、用意されたデッキ(GameDesign.md 18章)。基本セットの `PRESETS` と、
## カードを持っていなくてもランクマッチ以外で使える弾のお試し `TRIALS`。`face` は並びに立てる砂時計。
## `CardDeckSave` と同じ「Autoloadを使わずstaticで持つ」流儀。
##
## **カードのidと枚数だけを表として持つ**。カードを増やしたときにここを書き換える必要は
## 無いが、書き換えれば新しいカードをプリセットへ入れられる。30枚に足りない場合は
## コストの安い順に埋めるため、**表が古くなっても対局に入れなくなることはない**。

const PRESETS: Array[Dictionary] = [
	{
		"id": "basic",
		"face": "sand",
		"name": "基本",
		"summary": "軽いカードで砂の進み方と相打ちを素直に体験する",
		"cards":
		{
			"grain": 2,
			"wand": 2,
			"sand": 2,
			"shield": 2,
			"dash": 2,
			"dust": 2,
			"glass": 2,
			"drill": 2,
			"sword": 2,
			"echo": 2,
			"lock": 2,
			"twin": 2,
			"hammer": 2,
			"guard": 2,
			"wall": 2,
		},
	},
	{
		"id": "rush",
		"face": "lance",
		"name": "速攻",
		"summary": "疾走と貫通で早く殴りきる",
		"cards":
		{
			"grain": 2,
			"wand": 2,
			"glim": 2,
			"sand": 2,
			"dash": 2,
			"tick": 2,
			"drill": 2,
			"sword": 2,
			"vamp": 2,
			"echo": 2,
			"lance": 2,
			"twin": 2,
			"swarm": 2,
			"pike": 2,
			"wheel": 2,
		},
	},
	{
		"id": "heavy",
		"face": "tower",
		"name": "重厚",
		"summary": "守護と大型で受け止めて盤面で勝つ",
		"cards":
		{
			"husk": 2,
			"shield": 2,
			"watcher": 2,
			"glass": 2,
			"crown": 2,
			"lock": 2,
			"hammer": 2,
			"gate": 2,
			"guard": 2,
			"mirror": 2,
			"poison": 2,
			"glow": 2,
			"sweep": 2,
			"wall": 2,
			"tower": 2,
		},
	},
]

const TRIALS: Array[Dictionary] = [
	{
		"id": "grave",
		"pack": "first",
		"face": "necropolis",
		"name": "遺砂",
		"summary": "砕けるほど得をする",
		"cards":
		{
			"seed": 2,
			"husk": 2,
			"drift": 2,
			"moss": 2,
			"dust": 2,
			"flask": 2,
			"burial": 2,
			"vigil": 2,
			"sprout": 2,
			"relic": 2,
			"burst": 2,
			"cairn": 2,
			"awaken": 2,
			"shell": 2,
			"bloom": 1,
			"necropolis": 1,
		},
	},
	{
		"id": "echo",
		"pack": "first",
		"face": "maestro",
		"name": "反響",
		"summary": "反転が次の反転を呼ぶ",
		"cards":
		{
			"grain": 2,
			"wand": 2,
			"tick": 2,
			"dash": 2,
			"sand": 2,
			"delay": 2,
			"pivot": 2,
			"reverb": 2,
			"echo": 2,
			"drill": 2,
			"wheel": 2,
			"twin": 2,
			"page": 2,
			"glow": 2,
			"canon": 1,
			"maestro": 1,
		},
	},
	{
		"id": "blaze",
		"pack": "second",
		"face": "ignis",
		"name": "烈砂",
		"summary": "砂を急がせて攻めきる",
		"cards":
		{
			"grain": 2,
			"wand": 2,
			"tailwind": 2,
			"dash": 2,
			"tick": 2,
			"sand": 2,
			"spark": 2,
			"sword": 2,
			"drill": 2,
			"vamp": 2,
			"chaser": 2,
			"blaze": 2,
			"lance": 2,
			"twin": 2,
			"ignis": 1,
			"last_hour": 1,
		},
	},
	{
		"id": "bell",
		"pack": "second",
		"face": "carillon",
		"name": "早鐘",
		"summary": "マナを伸ばして大型を並べる",
		"cards":
		{
			"bell": 2,
			"shield": 2,
			"sand": 2,
			"gong": 2,
			"alarm": 2,
			"drill": 2,
			"echo": 2,
			"boiler": 2,
			"sunrise": 2,
			"lock": 2,
			"guard": 2,
			"clockwork": 2,
			"wall": 2,
			"carillon": 2,
			"dawn": 1,
			"promise": 1,
		},
	},
	{
		"id": "turncoat",
		"pack": "third",
		"face": "piper",
		"name": "寝返り",
		"summary": "相手の砂時計を奪う",
		"cards":
		{
			"shield": 2,
			"whistle": 2,
			"sand": 2,
			"bucket": 2,
			"charm": 2,
			"echo": 2,
			"hammer": 2,
			"pump": 2,
			"siphon": 2,
			"traitor": 2,
			"gate": 2,
			"lure": 2,
			"guard": 2,
			"sweep": 2,
			"piper": 1,
			"maelstrom": 1,
		},
	},
	{
		"id": "duel",
		"pack": "third",
		"face": "champion",
		"name": "決闘",
		"summary": "戦って勝ち残り、育っていく",
		"cards":
		{
			"squire": 2,
			"grain": 2,
			"sand": 2,
			"dash": 2,
			"shield": 2,
			"duelist": 2,
			"knight": 2,
			"sword": 2,
			"echo": 2,
			"hammer": 2,
			"gladiator": 2,
			"veteran": 2,
			"guard": 2,
			"wall": 2,
			"champion": 1,
			"drill": 1,
		},
	},
]


## 既定として使うプリセット(デッキを保存していないプレイヤー・誘導対局)。
static func basic() -> Array:
	return deck_of("basic")


## id からデッキ(CardData を30枚)を組む。足りない分はコストの安い順に補う。
static func deck_of(preset_id: String) -> Array:
	var row := row_of(preset_id)
	return CardDeckSave.default_deck() if row.is_empty() else build(row["cards"])


## id の行。無ければ空。
static func row_of(preset_id: String) -> Dictionary:
	for row: Dictionary in PRESETS + TRIALS:
		if row["id"] == preset_id:
			return row
	return {}


## 弾のお試しか(ランクマッチでは使えない)。
static func is_trial(preset_id: String) -> bool:
	return row_of(preset_id).has("pack")


## カードのidと枚数の表(GameDesign.md 13章のCPUデッキと共用)から30枚を組む。
static func build(counts: Dictionary) -> Array:
	var deck: Array = []
	for card_id: String in counts:
		var card := CardLibrary.find_by_id(card_id)
		if card == null:
			continue
		for i in int(counts[card_id]):
			if deck.size() < MatchState.DECK_SIZE:
				deck.append(card)
	if deck.size() < MatchState.DECK_SIZE:
		deck = _fill(deck)
	return deck


## 表に載っているカードが減った場合の保険。同名2枚の制限を守って安い順に埋める。
static func _fill(deck: Array) -> Array:
	var pool := CardLibrary.all_cards().duplicate()
	pool.sort_custom(func(a: CardData, b: CardData) -> bool: return a.cost < b.cost)
	for card: CardData in pool:
		while deck.size() < MatchState.DECK_SIZE and deck.count(card) < CardDeckSave.COPY_LIMIT:
			deck.append(card)
		if deck.size() >= MatchState.DECK_SIZE:
			break
	return deck
