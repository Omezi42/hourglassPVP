extends "res://tools/shorts/short_film.gd"
## とどめ問題ショート(縦長・約20秒)。最初の1手を3択で問い、外れを1つ実際に指して見せてから、
## 盤面を巻き戻して正解の手順でとどめまで指す。3択は `puzzle_choices.gd` が総当たりで選んだもの。
##
##   python tools/shorts/make_short.py puzzle 3

enum Line { ASK, TRY, MISS, ANSWER, FINISH }

const PuzzleSolver := preload("res://tools/shorts/puzzle_solver.gd")
const MINE := MatchState.Side.A
const FOE := MatchState.Side.B
const LETTERS := "ABC"

## 考える間。日が沈みきるまで、出ているカードの効果を字幕で順に送る。
const DISC_AT := Vector2(624, 312)
const SUNSET := 135.0
const NOTE_SECONDS := 2.2
const THINK_MIN := 3.4
const BEFORE_MOVE := 0.35
const BETWEEN_MOVES := 0.20
const MISS_HOLD := 0.35
const REWIND_SECONDS := 0.65
const FINISH_HOLD := 1.2
const TITLE_SMALL := 60
const TITLE_ASK := 84
const TITLE_CALL := 96
const TITLE_END := 128
## 印を置く所。駒は右の脇、札は左上。
const PIECE_MARK := Vector2(44.0, 76.0)
const CARD_MARK := Vector2(30.0, -38.0)

var _data: PuzzleStageData
var _choices: Array = []
var _used := {}


func _film() -> void:
	_data = PuzzleStageData.from_dict(script_data["puzzle"]["stage"], "forge")
	_choices = script_data["choices"]
	_used = _rehearse()
	_set_board()
	_mark_choices()
	overlay.set_head([[script_data["head"], TITLE_SMALL, false], ["最初の1手は?", TITLE_ASK, true]])
	overlay.set_caption(script_data["lines"][Line.ASK])
	await _warm_up()
	begin_capture()
	await _ask()
	await _miss()
	await _answer()


func _ask() -> void:
	say(Line.ASK)
	var notes: Array = script_data["notes"]
	var think := maxf(THINK_MIN, NOTE_SECONDS * notes.size())
	var seconds := _voice_ends - _clock + think
	create_tween().tween_method(_sink, 0.0, 1.0, seconds)
	await said()
	for note: String in notes:
		overlay.set_caption(note)
		await wait(think / notes.size())
	if notes.is_empty():
		await wait(think)


func _sink(k: float) -> void:
	var down := SUNSET * smoothstep(0.2, 1.0, k)
	match_screen._stage.scene.move_disc(DISC_AT + Vector2(0.0, down), 0.0)


func _miss() -> void:
	var shown: int = script_data["shown"]
	overlay.picked = shown
	var call := ["%sだと…" % LETTERS[shown], TITLE_CALL, false]
	overlay.set_head([call])
	say(Line.TRY)
	await wait(BEFORE_MOVE)
	perform(_choices[shown]["action"])
	await settle()
	await said()
	say(Line.MISS)
	overlay.set_head([call, ["あと%d、残る" % _choices[shown]["left"], TITLE_ASK, true]])
	overlay.mark_wrong()
	SoundBank.play(SoundBank.Sfx.DAMAGE_HEAVY)
	await said(MISS_HOLD)


func _answer() -> void:
	var before := standing()
	_set_board()
	rise_changed(before)
	_sink(0.0)
	overlay.cross = 0.0
	overlay.picked = script_data["answer"]
	overlay.set_head([["正解は%s" % LETTERS[overlay.picked], TITLE_CALL, true]])
	await wait(REWIND_SECONDS)
	say(Line.ANSWER)
	await wait(BEFORE_MOVE)
	var moves: Array = script_data["puzzle"]["solution"]
	for i in moves.size():
		if i == 1:
			await said()
			overlay.picks = []
			overlay.stock = []
		if i == moves.size() - 1:
			say(Line.FINISH)
		elif i > 0:
			overlay.set_caption(script_data["steps"][i])
		perform(moves[i])
		await settle()
		await wait(BETWEEN_MOVES)
	# 手順が画面の局面で通らなかったら、崩れた動画を残さずに失敗で終える。
	if int(match_screen.state.hp[FOE]) > 0:
		push_error("正解手順で相手の体力が0になりませんでした")
		_capturing = false
		get_tree().quit(1)
		return
	overlay.set_head([["決着", TITLE_END, true]])
	await said()
	await wait(FINISH_HOLD)


# --- 局面 -------------------------------------------------------------------


func _set_board() -> void:
	new_state()
	_fill(match_screen.state)
	arrange(_used["foe"], _used["own"], _data.hand_ids.size())
	show_state()


## 問題の局面(`PuzzleSolver.build()`・`CardMatchPuzzle` と同じ形)。
func _fill(state: MatchState) -> void:
	state.hp[MINE] = _data.own_hp
	state.hp[FOE] = _data.foe_hp
	state.max_mana[MINE] = _data.mana
	state.mana[MINE] = _data.mana
	state.coin_available[MINE] = false
	state.hand[MINE] = Array(_data.hand_ids).map(CardLibrary.find_by_id)
	state.hand[FOE] = []
	PuzzleSolver._place(state, MINE, _data.own_units)
	PuzzleSolver._place(state, FOE, _data.foe_units)


## 正解と外れを裏で指し、駒が立つ枠を調べる。
func _rehearse() -> Dictionary:
	var used := {"own": {}, "foe": {}}
	var lines: Array = [script_data["puzzle"]["solution"]]
	lines.append([_choices[script_data["shown"]]["action"]])
	for line: Array in lines:
		var state := PuzzleSolver.build(_data)
		_note(state, used)
		for action: Dictionary in line:
			MatchAction.apply(state, action)
			_note(state, used)
		state.free()
	return {"own": used["own"].keys(), "foe": used["foe"].keys()}


static func _note(state: MatchState, used: Dictionary) -> void:
	for slot in MatchState.BOARD_SIZE:
		if state.board[MINE][slot] != null:
			used["own"][slot] = true
		if state.board[FOE][slot] != null:
			used["foe"][slot] = true


# --- 3択の印 ----------------------------------------------------------------


func _mark_choices() -> void:
	var picks := []
	for choice: Dictionary in _choices:
		picks.append({"at": _mark_at(choice["action"]), "label": choice["label"]})
	overlay.picks = picks
	var state := match_screen.state
	var flips := int(state.flip_right_remaining[MINE])
	overlay.stock = ["マナ%d" % int(state.mana[MINE]), "反転権%d" % flips]


func _mark_at(action: Dictionary) -> Vector2:
	if action["type"] in ["play", "cast"]:
		var card: HandCard = match_screen._hand.cards[action["hand_index"]]
		return card.rect().position + CARD_MARK
	var side: int = action.get("target_side", MINE)
	var view := view_at(side, action["slot"])
	var middle := Vector2(CardView.BOARD_SIZE_PX.x * 0.5, 0.0)
	return view.get_transform() * (middle + PIECE_MARK)
