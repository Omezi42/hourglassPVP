extends "res://tools/shorts/short_film.gd"
## カード紹介ショート(縦長・約10秒)。**効果の見せ場の途中から始まり、最後のコマが最初の盤面へ戻る。**
## 見せ場は、台本に `scene` があればその局面、無ければカード詳細の実演と同じ局面(`CardEffectPlan`)。
##
## 台本の `beats` は `lines` の1行ごとの見せ方。`title` は見出し(空なら名前とコスト)、`show` は次のどれか。
##   play    見せ場の手を(前の行から続けて)指しながら話す
##   subject 見せ場が終わるのを待って、そのカードへ寄る
##   again   盤面を作り直し、別の能力(無ければ同じ見せ場)をもう一度見せて、最初の盤面へ戻す
##   reset   話しながら最初の盤面へ戻す
##
##   python tools/shorts/make_short.py card eye

const PuzzleSolver := preload("res://tools/shorts/puzzle_solver.gd")
const MINE := MatchState.Side.A
const FOE := MatchState.Side.B
const PLAY := "play"
const SUBJECT := "subject"
const AGAIN := "again"
const RESET := "reset"
## 最初の手を指してから撮り始めるまで。動いている途中から始める。
const HEAD_START := 0.10
const BETWEEN_ACTIONS := 0.12
const BEFORE_AGAIN := 0.35
## 最後に盤面を戻してから、輪がつながるまで。
const LOOP_HOLD := 0.75
const SUBJECT_ZOOM := 1.2
const NAME_PX := 84
const COST_PX := 46
const CARD_CENTER := Vector2(360, 640)
const CARD_UNIT := 2.75
const CARD_SECONDS := 0.24

var _card: CardData
var _kinds: Array[int] = []
var _acting := false
var _big_card: HandCard
## 何回目の攻撃か(台本が `count` なら数字を出す)。
var _strikes := 0


func _film() -> void:
	_card = CardLibrary.find_by_id(script_data["card"])
	_kinds = CardEffectPlan.kinds(_card)
	var actions := _set_scene(0)
	var beats: Array = script_data["beats"]
	_head(beats[0]["title"])
	overlay.set_caption(script_data["lines"][0])
	await _warm_up()
	_act(actions[0])
	await wait(HEAD_START)
	begin_capture()
	_act_on(actions.slice(1))
	for i in beats.size():
		var show: String = beats[i]["show"]
		if show != PLAY:
			while _acting:
				await get_tree().process_frame
		_head(beats[i]["title"])
		say(i)
		match show:
			SUBJECT:
				await _show_subject()
			AGAIN:
				await _show_again()
				await _close_loop()
			RESET:
				await _close_loop()
			_:
				await said()


func _head(title: String) -> void:
	if title != "":
		headline(title)
		return
	var numbers := [_card.cost, _card.initial_attack, _card.initial_health()]
	var cost := "コスト%d　攻撃力%d　体力%d" % numbers
	if _card.is_spell:
		cost = "コスト%d　砂術" % _card.cost
	overlay.set_head([[_card.display_name, NAME_PX, false], [cost, COST_PX, true]])


func _act(action: Dictionary) -> void:
	if script_data.get("count", false) and action["type"] == "attack":
		_strikes += 1
		var last: bool = action["target_slot"] < 0
		view_at(action["side"], action["slot"]).strike_impact.connect(
			overlay.count.bind(str(_strikes), last), CONNECT_ONE_SHOT
		)
	perform(action)


## 残りの手を続けて指す。話すのと並んで進む。
func _act_on(actions: Array) -> void:
	_acting = true
	await settle()
	for action: Dictionary in actions:
		await wait(BETWEEN_ACTIONS)
		_act(action)
		await settle()
	_acting = false


func _show_subject() -> void:
	var view := _subject_view()
	if view != null:
		look_at_piece(view, SUBJECT_ZOOM)
		await said()
		look_back()
		return
	_big_card = HandCard.new(_card)
	_big_card.open = 1.0
	_big_card.open_unit = CARD_UNIT
	_big_card.position = CARD_CENTER
	_big_card.set_words(CardWords.paragraphs(_card))
	_stage.add_child(_big_card)
	_stage.move_child(_big_card, overlay.get_index())
	create_tween().tween_method(_grow_card, 0.0, 1.0, CARD_SECONDS)
	await said()
	var tween := create_tween()
	tween.tween_method(_grow_card, 1.0, 0.0, CARD_SECONDS)
	tween.tween_callback(_big_card.queue_free)


func _grow_card(k: float) -> void:
	_big_card.unit = CARD_UNIT * lerpf(0.6, 1.0, ease(k, 0.4))
	_big_card.modulate.a = k
	_big_card.lay()


## 場に残っている、そのカードの駒。
func _subject_view() -> CardView:
	for slot in MatchState.BOARD_SIZE:
		var unit: CardInstance = match_screen.state.board[MINE][slot]
		if unit != null and unit.data == _card:
			return view_at(MINE, slot)
	return null


func _show_again() -> void:
	var before := standing()
	var actions := _set_scene(1 if _kinds.size() > 1 and not script_data.has("scene") else 0)
	rise_changed(before)
	await wait(BEFORE_AGAIN)
	await _act_on(actions)
	await said()
	_head(script_data["beats"][0]["title"])


## 最初の盤面へ戻す。次に再生されたとき、最初の手がそのまま続きに見える。
func _close_loop() -> void:
	var before := standing()
	_set_scene(0)
	rise_changed(before)
	await wait(LOOP_HOLD)
	await said()


## 見せ場の局面を作って置き、指す手を返す。
func _set_scene(index: int) -> Array:
	new_state()
	var state := match_screen.state
	var actions := _stage_on(state, index)
	var used := _rehearse(index)
	var hand: Array = state.hand[MINE]
	if not used["hand"]:
		hand.clear()
	arrange(used["foe"], used["own"], hand.size() if used["hand"] else 0)
	show_state()
	return actions


func _stage_on(state: MatchState, index: int) -> Array:
	if not script_data.has("scene"):
		var actions := CardEffectPlan.stage(state, MINE, _card, _kinds[index])
		_trim_hand(state)
		return actions
	var scene: Dictionary = script_data["scene"]
	for side in [MINE, FOE]:
		var rows: Array[String] = []
		rows.assign(scene["own" if side == MINE else "foe"])
		PuzzleSolver._place(state, side, rows)
		state.mana[side] = MatchState.MAX_MANA
		state.max_mana[side] = MatchState.MAX_MANA
	state.hp[FOE] = scene["foe_hp"]
	state.hand[MINE] = scene.get("hand", []).map(CardLibrary.find_by_id)
	return scene["actions"]


## 実演の手札の埋め草は出さない(見せるのはそのカードだけにする)。
func _trim_hand(state: MatchState) -> void:
	var hand: Array = state.hand[MINE]
	while hand.size() > 1 and hand.back().id in CardEffectPlan.HAND_FILLER:
		hand.pop_back()


## 同じ局面を裏で最後まで指し、使う枠と、手札を見せる要るかを調べる。
func _rehearse(index: int) -> Dictionary:
	var state := MatchState.new()
	var deck := CardPresetDecks.basic()
	state.start_match(deck, deck, MINE, 1, false, false)
	var actions := _stage_on(state, index)
	var used := {"foe": {}, "own": {}, "hand": actions[0]["type"] in ["play", "cast"]}
	_note_slots(state, used)
	for action: Dictionary in actions:
		var before: int = state.hand[MINE].size()
		MatchAction.apply(state, action)
		_note_slots(state, used)
		var spent := 1 if action["type"] in ["play", "cast"] and action["side"] == MINE else 0
		if state.hand[MINE].size() > before - spent and action["type"] != "end_turn":
			used["hand"] = true
	state.free()
	return {"foe": used["foe"].keys(), "own": used["own"].keys(), "hand": used["hand"]}


static func _note_slots(state: MatchState, used: Dictionary) -> void:
	for side in [MINE, FOE]:
		for slot in MatchState.BOARD_SIZE:
			if state.board[side][slot] != null:
				used["own" if side == MINE else "foe"][slot] = true
