extends SceneTree
## とどめ問題のショートの3択を作る(ヘッドレス。`make_short.py` が呼ぶ)。
## 正解の1手目と、**そのあとをどう続けても勝ちきれない1手目**を2つ、総当たりで確かめて並べる。
##
##   godot --headless --path . --script res://tools/shorts/puzzle_choices.gd \
##     -- --numbers=1,2 --out=(JSON)

const PuzzleSolver := preload("res://tools/shorts/puzzle_solver.gd")
const FirstMoves := preload("res://tools/shorts/first_moves.gd")


func _initialize() -> void:
	var numbers: PackedStringArray = []
	var out := ""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--numbers="):
			numbers = arg.trim_prefix("--numbers=").split(",")
		elif arg.begins_with("--out="):
			out = arg.trim_prefix("--out=")
	var book := FirstMoves.book()
	var made := {}
	for number in numbers:
		made[number] = _choices(book[int(number) - 1], int(number))
	var file := FileAccess.open(out, FileAccess.WRITE)
	file.store_string(JSON.stringify(made))
	file.close()
	quit()


## `FirstMoves.choices()` に、"steps": 正解手順の各手, "cards": 効果を持つカードのid, "guards": 守護の数 を足す。
func _choices(entry: Dictionary, number: int) -> Dictionary:
	var state := PuzzleSolver.build(PuzzleStageData.from_dict(entry["stage"], "forge"))
	var made := FirstMoves.choices(state, entry["solution"][0], number)
	made["steps"] = _steps(state, entry["solution"])
	made["cards"] = FirstMoves.notable_cards(state)
	made["guards"] = state.board[1].filter(FirstMoves.is_guard).size()
	state.free()
	return made


func _steps(state: MatchState, solution: Array) -> Array:
	var made := []
	var now := PuzzleSolver.clone(state)
	for action: Dictionary in solution:
		made.append(FirstMoves.describe(now, action, 0))
		MatchAction.apply(now, action)
	now.free()
	return made
