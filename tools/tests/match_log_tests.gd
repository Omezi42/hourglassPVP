extends RefCounted
## 対局ログの組み直し(GameDesign.md 9章「結果とログ」/ Architecture.md 4章)の検証。
## 実際の対局の信号から控えた記録が、手番の側・反対側へ正しく分かれ、並べても重ならないことを見る。

const A := MatchState.Side.A
const B := MatchState.Side.B
const VESSEL := CardMatchLogMoves.Kind.VESSEL
const PLAYER := CardMatchLogMoves.Kind.PLAYER
const FLIP_RIGHT := CardMatchLogMoves.Kind.FLIP_RIGHT
const WORDS := CardMatchLogMoves.Kind.WORDS
const PLENTY := 10
const NAMES := {A: "あなた", B: "相手"}
const SEEDS := [7]

var _assert: Callable


func run(assert_true: Callable) -> void:
	_assert = assert_true
	_test_play_and_attack_player()
	_test_attack_unit_breaks_both()
	_test_flip_right_on_foe()
	_test_turn_end_is_apart()
	_test_time_up_and_end()
	_test_trimmed_record_keeps_side()
	_test_whole_matches_fit()


func _test_play_and_attack_player() -> void:
	var state := _new_match()
	var log := _log_of(state)
	_put(state, A, 1, "sand", 3, 4)
	state.attack(A, 1, -1)
	var turn := _turns(log)[-1]
	var move := turn.moves[-1]
	_assert.call(move.attack and move.near.size() == 1 and move.far.size() == 1, "攻撃は器と矢印の先の2つ")
	_assert.call(move.near[0].card.id == "sand", "矢印の手前は攻めた器")
	var struck := move.far[0]
	_assert.call(struck.kind == PLAYER and struck.side == B, "矢印の先は相手")
	_assert.call(struck.amount == -3, "減ったHPは攻撃の矢印の先に入る")
	var hp := MatchState.INITIAL_HP
	_assert.call(turn.hp == {B: Vector2i(hp, hp - 3)}, "ターンのHPは前と後を持つ")
	log.free()


func _test_attack_unit_breaks_both() -> void:
	var state := _new_match()
	var log := _log_of(state)
	_put(state, A, 0, "sand", 5, 1)
	_put(state, B, 0, "sand", 5, 1)
	state.attack(A, 0, 0)
	var move := _turns(log)[-1].moves[-1]
	_assert.call(move.near.size() == 1 and move.far.size() == 1, "相打ちで器は増えない(同じカードどうしでも)")
	_assert.call(move.near[0].broken and move.far[0].broken, "相打ちは両方が倒れる")
	_assert.call(move.near[0].note == CardMatchLogMoves.BROKEN, "砕けたと書く")
	log.free()


func _test_flip_right_on_foe() -> void:
	var state := _new_match()
	var log := _log_of(state)
	_put(state, B, 2, "sand", 4, 1)
	state.flip_right_remaining[A] = 1
	_assert.call(state.use_flip_right(A, B, 2), "反転権を使える")
	var move := _turns(log)[-1].moves[-1]
	_assert.call(move.near[0].kind == FLIP_RIGHT, "手前は反転権の印")
	var cell := move.far[0]
	_assert.call(cell.flipped and cell.attack == 1 and cell.health == 4, "返ったあとの値を添える")
	_assert.call(cell.note == CardMatchLogMoves.FLIPPED, "反転と書く")
	log.free()


## ターンの終わりに砂が落ちて砕けた器は、その前の攻撃に付けない。
func _test_turn_end_is_apart() -> void:
	var state := _new_match()
	var log := _log_of(state)
	_put(state, A, 0, "sand", 2, 5)
	_put(state, A, 3, "sand", 4, 1)
	state.attack(A, 0, -1)
	state.end_turn()
	var turn := _turns(log)[-2]
	_assert.call(turn.moves.size() == 2, "砂で起きたことは別に並ぶ")
	var last := turn.moves[-1]
	_assert.call(last.ending and not last.attack, "手ではない")
	_assert.call(last.near.size() == 1 and last.near[0].broken, "砕けた器だけが並ぶ")
	_assert.call(turn.moves[0].near.size() == 1, "攻撃のほうには付かない")
	log.free()


func _test_time_up_and_end() -> void:
	var state := _new_match()
	var log := _log_of(state)
	state.time_up(A)
	var words := _turns(log)[0].moves[0].near[0]
	_assert.call(words.kind == WORDS and words.heading == "時間切れ", "時間切れも1手")
	_assert.call(words.reason == "1回目。3回で敗北", "何回目かを添える")
	_put(state, B, 0, "sand", 99, 1)
	state.attack(B, 0, -1)
	var end := _turns(log)[-1].moves[-1].near[0]
	_assert.call(end.heading == "相手の勝利", "決着も1手")
	_assert.call(end.reason == "あなたのHPが0", "決着の要因は負けた側を主にして書く")
	log.free()


## 古い記録を捨てて手番の始まりが無くなっても、誰の番かは失わない。
func _test_trimmed_record_keeps_side() -> void:
	var state := _new_match()
	var log := _log_of(state)
	_put(state, A, 1, "sand", 3, 4)
	state.attack(A, 1, -1)
	log._entries.pop_front()
	log._entries.pop_front()
	var turn := _turns(log)[0]
	_assert.call(turn.side == A, "手番の側は1件ごとに持つ")
	_assert.call(turn.moves[0].far[0].amount == -3, "手が欠けても起きたことは残る")
	log.free()


## CPU同士の1局ぶんを横と縦で並べ、どの1つも左右の幅に収まり、同じ段の隣と重ならない。
func _test_whole_matches_fit() -> void:
	var strata := SandStrata.new()
	for seed_value: int in SEEDS:
		var state := MatchState.new()
		var log := _log_of(state)
		var decks := [CardPresetDecks.deck_of("rush"), CardPresetDecks.deck_of("heavy")]
		state.start_match(decks[0], decks[1], A, seed_value, true, false)
		var cpus := [CardCpuStrategy.new(), CardCpuStrategy.new()]
		while not state.is_match_over():
			cpus[state.current_turn].take_turn(state, state.current_turn)
		var turns := _turns(log)
		_assert.call(turns.size() == state.turn_count, "ターンの数だけ層がある")
		var hp := {A: MatchState.INITIAL_HP, B: MatchState.INITIAL_HP}
		for turn in turns:
			for side: int in turn.hp:
				_assert.call(turn.hp[side].x == hp[side], "HPは前のターンの続きから始まる")
				hp[side] = turn.hp[side].y
		_assert.call(hp == {A: state.hp[A], B: state.hp[B]}, "最後のHPは盤面と同じ")
		for portrait: bool in [false, true]:
			var look := CardMatchLogLook.of(portrait)
			for turn in turns:
				var block := CardMatchLogBlock.new(turn, NAMES, [A, B], look, strata, false, 0.0)
				_check_fit(block, look, turn)
				block.free()
		log.free()
	strata.free()


func _check_fit(
	block: CardMatchLogBlock, look: CardMatchLogLook, turn: CardMatchLogMoves.Turn
) -> void:
	var count := 0
	var before := Rect2()
	for item: Dictionary in block._items:
		var at: Rect2 = item["at"]
		count += int(item.has("cell"))
		var inside := at.position.x >= look.flow_from and at.end.x <= look.flow_to + 0.5
		_assert.call(inside and at.end.y <= block.size.y, "ターン%dの並びが幅に収まる" % turn.number)
		var apart := at.position.y > before.position.y or at.position.x >= before.end.x - 0.5
		_assert.call(apart, "ターン%dの隣と重ならない" % turn.number)
		before = at
	var wanted := 0
	for move in turn.moves:
		wanted += move.near.size() + move.far.size()
	_assert.call(count == wanted, "ターン%dの出来事がすべて並ぶ" % turn.number)


# --- 道具 -----------------------------------------------------------------


func _turns(log: CardMatchLog) -> Array[CardMatchLogMoves.Turn]:
	return CardMatchLogMoves.turns(log._entries)


## 画面を組み立てずに、記録だけを使う。
func _log_of(state: MatchState) -> CardMatchLog:
	var log := CardMatchLog.new()
	log.visible = false
	log.set_perspective(A)
	if state.hp.is_empty():
		state.hp = {A: MatchState.INITIAL_HP, B: MatchState.INITIAL_HP}
	log.watch(state)
	if state.turn_count > 0:
		log._on_turn_started(state.current_turn)
	return log


func _new_match() -> MatchState:
	var state := MatchState.new()
	var deck := CardPresetDecks.deck_of("rush")
	state.start_match(deck, deck, A, 1, false, false)
	for side in [A, B]:
		state.mana[side] = PLENTY
	return state


func _put(state: MatchState, side: int, slot: int, id: String, attack: int, health: int) -> void:
	var unit := CardInstance.new(CardLibrary.find_by_id(id))
	unit.attack = attack
	unit.health = health
	unit.summoned_this_turn = false
	state.board[side][slot] = unit
