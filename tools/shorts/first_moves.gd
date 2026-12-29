extends RefCounted
## 1問の「最初の1手の3択」を総当たりで作る。とどめ問題のショート(`puzzle_choices.gd`)と
## 攻略サイトの今日の1問(`tools/export_wiki_data.gd`)が同じ3択を出すための共通部品。

const PuzzleSolver := preload("res://tools/shorts/puzzle_solver.gd")
const BOOK_PATH := "res://tools/shorts/puzzles.json"
const WRONG_COUNT := 2
const NODE_BUDGET := 400000
const FOE_PLAYER := "相手プレイヤー"
const AIM_PAIR := "%sと%s"


static func book() -> Array:
	return JSON.parse_string(FileAccess.get_file_as_string(BOOK_PATH))


## 正解の1手目と、惜しい外れの1手目。{"choices": [{action, kind, name, aim, left}], "answer": 正解の番号,
## "shown": 先に見せる外れの番号}。外れが足りなければ、あるだけを返す(無ければ `shown` は -1)。
static func choices(state: MatchState, answer: Dictionary, number: int) -> Dictionary:
	var picked := [describe(state, answer, 0)]
	picked.append_array(_wrong_moves(state, place_of(answer)).slice(0, WRONG_COUNT))
	var turn := number % picked.size()
	var order: Array = picked.slice(turn) + picked.slice(0, turn)
	return {
		"choices": order,
		"answer": order.find(picked[0]),
		"shown": order.find(picked[1]) if picked.size() > 1 else -1,
	}


static func is_guard(unit: CardInstance) -> bool:
	return unit != null and unit.has_keyword(CardEnums.Keyword.GUARD)


## 局面に出ている、効果か語を持つカード(手札・自分・相手の順)。
static func notable_cards(state: MatchState) -> Array:
	var ids := []
	var seen: Array = state.hand[0].duplicate()
	for side in [0, 1]:
		for unit: CardInstance in state.board[side]:
			if unit != null:
				seen.append(unit.data)
	for card: CardData in seen:
		var plain := card.effects.is_empty() and card.keywords.is_empty()
		if card.id not in ids and not plain:
			ids.append(card.id)
	return ids


## 外れの1手目。印を置く場所ごとに1つ、惜しいもの(残りが小さいもの)から並べる。
static func _wrong_moves(state: MatchState, answer_place: String) -> Array:
	var solver := PuzzleSolver.new()
	solver.node_budget = NODE_BUDGET
	var places := {}
	for action: Dictionary in PuzzleSolver.actions(state):
		var place := place_of(action)
		if place == answer_place:
			continue
		var child := PuzzleSolver.step(state, action)
		if child == null:
			continue
		var left := solver._min_foe_hp(child)
		child.free()
		var kept: Dictionary = places.get(place, {})
		# 勝てる手が1つでもある場所は、外れの印を置くと紛らわしいため使わない。
		if left <= 0 or kept.is_empty() or (kept["left"] > 0 and left < kept["left"]):
			places[place] = describe(state, action, left)
	if solver.aborted:
		return []
	var wrong := places.values().filter(func(move: Dictionary) -> bool: return move["left"] > 0)
	wrong.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["left"] < b["left"])
	return wrong


## 印を置く場所(同じ駒・同じ札への手は1つに数える)。
static func place_of(action: Dictionary) -> String:
	if action["type"] in ["play", "cast"]:
		return "hand:%d" % int(action["hand_index"])
	return "%d:%d" % [int(action.get("target_side", 0)), int(action["slot"])]


## 画面と読み上げに使う、手の名前。
static func describe(state: MatchState, action: Dictionary, left: int) -> Dictionary:
	var move := {"action": action, "left": left, "kind": action["type"], "aim": ""}
	match action["type"]:
		"play", "cast":
			move["name"] = state.hand[0][int(action["hand_index"])].display_name
			var target: Dictionary = action["target"]
			if not target.is_empty():
				move["aim"] = _aim_words(state, target)
		"attack":
			move["name"] = _name_at(state, 0, int(action["slot"]))
			if int(action["target_slot"]) >= 0:
				move["aim"] = _name_at(state, 1, int(action["target_slot"]))
		_:
			move["kind"] = "flip"
			var side := int(action.get("target_side", 0))
			move["name"] = _name_at(state, side, int(action["slot"]))
	return move


## 対象の名前。2体を選ぶ札は、選ぶ順に両方を並べる。
static func _aim_words(state: MatchState, target: Dictionary) -> String:
	var side := int(target["side"])
	var slot := int(target["slot"])
	if slot < 0:
		return FOE_PLAYER
	if target.has(CardTurncoatEffects.ATTACKER_KEY):
		var sent := _name_at(state, side, int(target[CardTurncoatEffects.ATTACKER_KEY]))
		return AIM_PAIR % [sent, _name_at(state, side, slot)]
	if target.has(CardDuelEffects.OWN_SLOT_KEY):
		var own := _name_at(state, 0, int(target[CardDuelEffects.OWN_SLOT_KEY]))
		return AIM_PAIR % [_name_at(state, side, slot), own]
	return _name_at(state, side, slot)


static func _name_at(state: MatchState, side: int, slot: int) -> String:
	return state.board[side][slot].data.display_name
