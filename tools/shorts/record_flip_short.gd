extends "res://tools/shorts/short_film.gd"
## 「ひっくり返す」ショート(縦長・約10秒)。このゲームが何なのかを知らない人へ、体力と攻撃力の入れ替わりだけを見せる。
## **反転の途中から始まり、とどめのあと最初の盤面へ戻る。**
##
## 台本(`flip_lines.json`)の `beats` は1行ごとの見出し・読み上げ・指す手。手の無い最後の行で盤面を戻す。
##
##   python tools/shorts/make_short.py flip sand

const PuzzleSolver := preload("res://tools/shorts/puzzle_solver.gd")
const MINE := MatchState.Side.A
const FOE := MatchState.Side.B
## 最初の手を指してから撮り始めるまで。動いている途中から始める。
const HEAD_START := 0.10
## 言い始めてから指すまで。
const BEFORE_MOVE := 0.45
const FINISH_HOLD := 0.5
## 自分の駒の数字と、添える名前の間。
const TAG_GAP := 8.0
## 最後に盤面を戻してから、輪がつながるまで。
const LOOP_HOLD := 0.75


func _film() -> void:
	var beats: Array = script_data["beats"]
	_set_scene()
	headline(beats[0]["title"])
	overlay.set_caption(script_data["lines"][0])
	_tag_stats()
	await _warm_up()
	perform(beats[0]["actions"][0])
	await wait(HEAD_START)
	begin_capture()
	say(0)
	await settle()
	await said()
	for i in range(1, beats.size()):
		var actions: Array = beats[i]["actions"]
		if actions.is_empty():
			await _close(i)
			return
		headline(beats[i]["title"])
		say(i)
		await wait(BEFORE_MOVE)
		for action: Dictionary in actions:
			if action["type"] == "attack":
				overlay.tags = []
			perform(action)
			await settle()
		await said()


## とどめが通っていることを確かめ、最初の盤面へ戻してから締めの一言を話す。
func _close(index: int) -> void:
	if int(match_screen.state.hp[FOE]) > 0:
		push_error("台本の手で相手の体力が0になりませんでした")
		_capturing = false
		get_tree().quit(1)
		return
	await wait(FINISH_HOLD)
	var before := standing()
	_set_scene()
	_tag_stats()
	rise_changed(before)
	headline(script_data["beats"][index]["title"])
	say(index)
	await said(LOOP_HOLD)


func _set_scene() -> void:
	new_state()
	var state := match_screen.state
	var scene: Dictionary = script_data["scene"]
	var used := {}
	for side in [MINE, FOE]:
		var rows: Array[String] = []
		rows.assign(scene["own" if side == MINE else "foe"])
		PuzzleSolver._place(state, side, rows)
		used[side] = range(rows.size()).filter(func(i: int) -> bool: return rows[i] != "-")
	state.hp[FOE] = scene["foe_hp"]
	state.hand[MINE] = []
	piece_limit = scene.get("piece_scale", piece_limit)
	foe_foot_y = scene.get("foe_foot", foe_foot_y)
	own_foot_y = scene.get("own_foot", own_foot_y)
	arrange(used[FOE], used[MINE], 0)
	show_state()


## 駒の数字に「攻撃力」「体力」を添える。どちらの数字が入れ替わったのかを初見で分かるようにするため。
## 相手の駒には、台本の `tag_foe` があるときだけ添える。
func _tag_stats() -> void:
	overlay.tags = []
	var views := layout.own_slots.map(func(slot: int) -> CardView: return view_at(MINE, slot))
	if script_data["scene"].get("tag_foe", false):
		views += layout.foe_slots.map(func(slot: int) -> CardView: return view_at(FOE, slot))
	for view: CardView in views:
		if view.card == null:
			continue
		var reach := Vector2(CardView.STAT_RADIUS * view.stat_scale + TAG_GAP, 0.0)
		var place := view.get_transform()
		overlay.tags.append(["攻撃力", place * (view.stats.at(false) - reach), true])
		overlay.tags.append(["体力", place * (view.stats.at(true) + reach), false])
