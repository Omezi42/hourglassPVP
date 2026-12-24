class_name GuideScene
extends RefCounted
## 覚える画面で見せる、止めた局面(GameDesign.md 16章・20章)。`GuideBoard` が本物の対局画面へ流し込む。

## 枠の並びどおりの [カードのid, 体力, 攻撃力]。空の枠は空の配列。
var own_units: Array = []
var foe_units: Array = []
var hand: Array[String] = []
var foe_hand := 4
var own_hp := MatchState.INITIAL_HP
var foe_hp := MatchState.INITIAL_HP
var mana := 1
var max_mana := 1
var foe_mana := 1
## 引いた後の山札の枚数(自分, 相手)。
var decks := Vector2i(26, 26)
## 墓地に置いておく札の枚数(自分, 相手)。
var graves := Vector2i.ZERO
## コインを持っている側(自分, 相手)。
var coins := Vector2i.ZERO
## 出したばかりの枠と、攻撃を終えた枠。
var fresh_slot := -1
var spent_slot := -1
## 時計の残り。負なら時計の無い対局。
var seconds := -1.0


## 「画面の見かた」の1枚。砂の比の違う3つの同じ砂時計・守護・硝子・状態の違う駒を並べる。
static func whole() -> GuideScene:
	var scene := GuideScene.new()
	scene.foe_units = [
		[],
		["sand", 5, 0],
		["sand", 3, 2],
		["sand", 1, 4],
		["mirror", 5, 3],
		[],
	]
	scene.own_units = [
		[],
		["shield", 3, 1],
		["lock", 5, 3],
		["eye", 6, 0],
		["crown", 5, 1],
		[],
	]
	scene.spent_slot = 2
	scene.fresh_slot = 3
	scene.hand = ["sand", "dash", "shot", "tower"]
	scene.own_hp = 17
	scene.foe_hp = 11
	scene.mana = 5
	scene.max_mana = 6
	scene.foe_mana = 5
	scene.decks = Vector2i(19, 18)
	scene.graves = Vector2i(5, 6)
	scene.coins = Vector2i(1, 0)
	scene.seconds = 42.0
	return scene


## 遊び方「相手のHPを0にしたら勝ち」。あと1度の攻撃で決まる局面。
static func last_blow() -> GuideScene:
	var scene := whole()
	scene.foe_units = [[], [], [], [], [], []]
	scene.own_units = [[], [], ["sand", 2, 3], ["crown", 2, 4], [], []]
	scene.fresh_slot = -1
	scene.spent_slot = -1
	scene.foe_hp = 4
	return scene


## 遊び方「後手はコインを1つ持つ」。後手の最初の番。
static func second_turn() -> GuideScene:
	var scene := GuideScene.new()
	scene.foe_units = [[], [], ["wick", 2, 1], [], [], []]
	scene.own_units = [[], [], [], [], [], []]
	scene.hand = ["wick", "sand", "shield", "crown", "tower"]
	scene.foe_hand = 3
	scene.decks = Vector2i(25, 26)
	scene.coins = Vector2i(1, 0)
	return scene


## 作り直した局面 `state` へ流し込む。`mine` は自分の側。
func pour_into(state: MatchState, mine: int) -> void:
	var foe := MatchState.other_side(mine)
	state.board[mine] = _row(own_units)
	state.board[foe] = _row(foe_units)
	for slot: int in [fresh_slot, spent_slot]:
		if slot < 0:
			continue
		var unit: CardInstance = state.board[mine][slot]
		unit.summoned_this_turn = slot == fresh_slot
		unit.attacks_this_turn = 1 if slot == spent_slot else 0
	state.hand[mine] = hand.map(CardLibrary.find_by_id)
	state.hand[foe] = CardPresetDecks.basic().slice(0, foe_hand)
	state.hp[mine] = own_hp
	state.hp[foe] = foe_hp
	state.mana[mine] = mana
	state.max_mana[mine] = max_mana
	state.mana[foe] = foe_mana
	state.max_mana[foe] = foe_mana
	state.deck[mine] = CardPresetDecks.basic().slice(0, decks.x)
	state.deck[foe] = CardPresetDecks.basic().slice(0, decks.y)
	state.graveyard[mine] = CardPresetDecks.basic().slice(0, graves.x)
	state.graveyard[foe] = CardPresetDecks.basic().slice(0, graves.y)
	state.coin_available[mine] = coins.x > 0
	state.coin_available[foe] = coins.y > 0


static func _row(units: Array) -> Array:
	var row: Array = []
	for entry: Array in units:
		if entry.is_empty():
			row.append(null)
			continue
		var unit := CardInstance.new(CardLibrary.find_by_id(entry[0]))
		unit.health = entry[1]
		unit.attack = entry[2]
		unit.summoned_this_turn = false
		row.append(unit)
	return row
