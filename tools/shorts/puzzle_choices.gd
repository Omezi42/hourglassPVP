extends SceneTree
## とどめ問題のショートの3択を作る(ヘッドレス。`make_short.py` が呼ぶ)。
## 正解の1手目と、**そのあとをどう続けても勝ちきれない1手目**を2つ、総当たりで確かめて並べる。
##
##   godot --headless --path . --script res://tools/shorts/puzzle_choices.gd \
##     -- --numbers=1,2 --out=(JSON)

const PuzzleSolver := preload("res://tools/shorts/puzzle_solver.gd")
const BOOK_PATH := "res://tools/shorts/puzzles.json"
const WRONG_COUNT := 2
const NODE_BUDGET := 400000


func _initialize() -> void:
	var numbers: PackedStringArray = []
	var out := ""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--numbers="):
			numbers = arg.trim_prefix("--numbers=").split(",")
		elif arg.begins_with("--out="):
			out = arg.trim_prefix("--out=")
	var book: Array = JSON.parse_string(FileAccess.get_file_as_string(BOOK_PATH))
	var made := {}
	for number in numbers:
		made[number] = _choices(book[int(number) - 1], int(number))
	var file := FileAccess.open(out, FileAccess.WRITE)
	file.store_string(JSON.stringify(made))
	file.close()
	quit()


## {"choices": [{action, kind, name, aim, left}], "answer": 正解の番号, "shown": 先に見せる外れの番号,
## "steps": 正解手順の各手, "cards": 効果を持つカードのid, "guards": 守護の数}。
## 外れが足りなければ、あるだけを返す(無ければ `shown` は -1)。
func _choices(entry: Dictionary, number: int) -> Dictionary:
	var stage := PuzzleStageData.from_dict(entry["stage"], "forge")
	var state := PuzzleSolver.build(stage)
	var answer: Dictionary = entry["solution"][0]
	var wrong := _wrong_moves(state, place_of(answer))
	var picked := [_describe(state, answer, 0)]
	picked.append_array(wrong.slice(0, WRONG_COUNT))
	var turn := number % picked.size()
	var order: Array = picked.slice(turn) + picked.slice(0, turn)
	var shown := order.find(picked[1]) if picked.size() > 1 else -1
	var made := {
		"choices": order,
		"answer": order.find(picked[0]),
		"shown": shown,
		"steps": _steps(state, entry["solution"]),
		"cards": _cards(state),
		"guards": state.board[1].filter(_guards).size(),
	}
	state.free()
	return made


static func _guards(unit: CardInstance) -> bool:
	return unit != null and unit.has_keyword(CardEnums.Keyword.GUARD)


## 局面に出ている、効果か語を持つカード(手札・自分・相手の順)。
func _cards(state: MatchState) -> Array:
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


func _steps(state: MatchState, solution: Array) -> Array:
	var made := []
	var now := PuzzleSolver.clone(state)
	for action: Dictionary in solution:
		made.append(_describe(now, action, 0))
		MatchAction.apply(now, action)
	now.free()
	return made


## 外れの1手目。印を置く場所ごとに1つ、惜しいもの(残りが小さいもの)から並べる。
func _wrong_moves(state: MatchState, answer_place: String) -> Array:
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
			places[place] = _describe(state, action, left)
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
func _describe(state: MatchState, action: Dictionary, left: int) -> Dictionary:
	var move := {"action": action, "left": left, "kind": action["type"], "aim": ""}
	match action["type"]:
		"play", "cast":
			move["name"] = state.hand[0][int(action["hand_index"])].display_name
			var target: Dictionary = action["target"]
			if not target.is_empty():
				move["aim"] = _name_at(state, int(target["side"]), int(target["slot"]))
		"attack":
			move["name"] = _name_at(state, 0, int(action["slot"]))
			if int(action["target_slot"]) >= 0:
				move["aim"] = _name_at(state, 1, int(action["target_slot"]))
		_:
			move["kind"] = "flip"
			var side := int(action.get("target_side", 0))
			move["name"] = _name_at(state, side, int(action["slot"]))
	return move


func _name_at(state: MatchState, side: int, slot: int) -> String:
	return state.board[side][slot].data.display_name
