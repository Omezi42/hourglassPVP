extends SceneTree
## 対局の操作の通し確認(GameDesign.md 9章「操作」・Architecture.md 10.25節)。本物の対局画面へマウスの動きを送り、
## 引く・押す・取り消すのそれぞれで、状態と札の姿が狙いどおりになるかを見る。
## 引数に `landscape` / `portrait` を渡すと、その向きだけを回す(`check.sh` は2つを同時に動かす)。
## `scripts/ui/` を読むため `run_tests.gd` とは別に `tools/check.sh` から起動する。

const SCREEN_SIZES := {false: Vector2(1280, 720), true: Vector2(720, 1280)}
const MANA := 10
## 指を1か所から別の所へ運ぶときの刻み。
const GLIDE_STEPS := 6
const MAX_WAIT_FRAMES := 900
## 演出を早回しにする倍率。
const HASTE := 6.0

var _s: CardMatchScreen
var _at := Vector2.ZERO
var _held := false
var _failed := 0
var _where := ""


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	Engine.time_scale = HASTE
	var only := OS.get_cmdline_user_args()
	for portrait: bool in SCREEN_SIZES:
		if not only.is_empty() and only[0] != _title(portrait):
			continue
		await _open(portrait)
		for name: String in [
			"place_by_drag",
			"place_far_away",
			"place_by_tap",
			"put_back_by_drag",
			"put_back_by_right_click",
			"place_and_aim",
			"aim_two_steps",
			"aim_foe_pair",
			"choose_from_grave",
			"cast_by_drag",
			"flip_by_pull",
			"flip_half_way",
			"flip_by_button",
			"flip_hits_after_flight",
			"attack_by_pull",
			"leave_window_while_pulling",
			"leave_window_while_carrying",
			"touch_taken_while_pulling",
			"attack_face_by_tap",
			"refuse_past_guard",
			"grain_by_drag",
			"too_little_mana",
			"turn_moves_on_while_holding",
			"turn_layout_while_holding",
			"nothing_on_foe_turn",
			"end_turn_asks_target",
			"end_turn_remembers_target",
			"end_turn_cancelled",
			"end_turn_asks_nobody",
		]:
			_where = "%s/%s" % [_title(portrait), name]
			await call("_case_" + name)
			await _release_all()
		_s.queue_free()
		await process_frame
	print("match gesture %s" % ("passed" if _failed == 0 else "FAILED: %d" % _failed))
	quit(1 if _failed > 0 else 0)


func _title(portrait: bool) -> String:
	return "portrait" if portrait else "landscape"


func _expect(ok: bool, what: String) -> void:
	if ok:
		return
	_failed += 1
	print("FAILED %s: %s" % [_where, what])


# --- 盤面 -----------------------------------------------------------------


func _open(portrait: bool) -> void:
	ScreenOrientation.force_portrait_for_test(portrait)
	CardMatchLayout.choose(portrait)
	root.size = SCREEN_SIZES[portrait]
	root.content_scale_size = SCREEN_SIZES[portrait]
	_s = CardMatchScreen.new()
	_s.size = SCREEN_SIZES[portrait]
	root.add_child(_s)
	await process_frame
	var deck := _deck()
	_s.start_cpu_match(deck, deck.duplicate())
	_s._cpu = null
	_s._opening.stop()
	_s._interactive = false
	_s._on_mulligan_confirmed([])
	_s._interactive = true
	_s._hand.fade(true, 0.0)
	_s.apply_orientation(portrait)


func _deck() -> Array:
	var deck: Array = []
	for i in MatchState.DECK_SIZE:
		deck.append(CardLibrary.find_by_id("sand"))
	return deck


func _set_up(hand: Array, mine := {}, foes := {}) -> MatchState:
	var state := _s.state
	var my := _s.my_side
	var foe := MatchState.other_side(my)
	state.current_turn = my
	for side in [my, foe]:
		state.board[side].fill(null)
		state.mana[side] = MANA
		state.max_mana[side] = MANA
		state.hp[side] = MatchState.INITIAL_HP
		state.flip_right_remaining[side] = 2
	for slot: int in mine:
		state.board[my][slot] = _unit(mine[slot])
	for slot: int in foes:
		state.board[foe][slot] = _unit(foes[slot])
	var cards: Array = []
	for id: String in hand:
		cards.append(CardLibrary.find_by_id(id))
	state.hand[my] = cards
	_s.refresh()
	await _settle()
	return state


## `[カードid, 体力, 攻撃力]`。
func _unit(spec: Array) -> CardInstance:
	var unit := CardInstance.new(CardLibrary.find_by_id(spec[0]))
	unit.health = spec[1]
	unit.attack = spec[2]
	unit.summoned_this_turn = false
	return unit


# --- 指 -------------------------------------------------------------------


func _frames(count: int) -> void:
	for i in count:
		await process_frame


func _move(to: Vector2) -> void:
	var from := _at
	for i in range(1, GLIDE_STEPS + 1):
		var event := InputEventMouseMotion.new()
		event.position = from.lerp(to, float(i) / GLIDE_STEPS)
		event.global_position = event.position
		event.relative = event.position - _at
		event.button_mask = MOUSE_BUTTON_MASK_LEFT if _held else 0
		_at = event.position
		root.push_input(event, true)
		await process_frame
	await _frames(3)


func _button(pressed: bool, index := MOUSE_BUTTON_LEFT) -> void:
	if index == MOUSE_BUTTON_LEFT:
		_held = pressed
	var event := InputEventMouseButton.new()
	event.position = _at
	event.global_position = _at
	event.button_index = index
	event.pressed = pressed
	root.push_input(event, true)
	await _frames(2)


## 指を下ろしている間は早回しをやめる。替えたコマの残りはまだ早回しの長さで数えられるので、1コマ待つ。
func _stop_haste() -> void:
	Engine.time_scale = 1.0
	await process_frame


func _tap(at: Vector2) -> void:
	await _move(at)
	# 押していた長さで「押した」と「押さえた」を分けるため。
	await _stop_haste()
	await _button(true)
	await _button(false)
	Engine.time_scale = HASTE


func _drag(points: Array) -> void:
	await _move(points[0])
	# 指の速さで読み分けるため(早回しのままだと、コマが遅いときに指がのろく見え、隣の枠へ出る)。
	await _stop_haste()
	await _button(true)
	for i in range(1, points.size()):
		await _move(points[i])
	Engine.time_scale = HASTE


func _release_all() -> void:
	if _held:
		await _button(false)
	_s.selection.clear()
	_s._pile.visible = false
	_s.refresh()
	await _settle()
	await _move(_rest())


## 演出が終わり、札が並びへ戻るまで。
func _settle() -> void:
	await _frames(4)
	for i in MAX_WAIT_FRAMES:
		if not _s.strike_busy() and not _s.effects.placing():
			break
		await process_frame
	await _frames(20)


func _rest() -> Vector2:
	return Vector2(_s.size.x * 0.5, 4.0)


func _card_at(index: int) -> Vector2:
	return _s.hand_card_center(index)


func _own(slot: int) -> Vector2:
	return _s._gesture.body_of(_s.my_side, slot).get_center()


func _foe(slot: int) -> Vector2:
	return _s._gesture.body_of(MatchState.other_side(_s.my_side), slot).get_center()


func _mine(slot: int) -> CardInstance:
	return _s.state.board[_s.my_side][slot]


func _theirs(slot: int) -> CardInstance:
	return _s.state.board[MatchState.other_side(_s.my_side)][slot]


func _hand_size() -> int:
	return _s.state.hand[_s.my_side].size()


func _all_home(count: int) -> void:
	_expect(_hand_size() == count, "手札は%d枚のはずが%d枚" % [count, _hand_size()])
	_expect(_s._hand.cards.size() == count, "見えている札は%d枚のはずが%d枚" % [count, _s._hand.cards.size()])
	_expect(_s.selection.is_empty(), "選択が残っている")


# --- 場面 -----------------------------------------------------------------


func _case_place_by_drag() -> void:
	await _set_up(["sand", "shield"])
	await _drag([_card_at(0), _own(2)])
	_expect(_s.selection.landing == 2, "くぼみに立っていない")
	await _button(false)
	await _settle()
	_expect(_mine(2) != null and _mine(2).data.id == "sand", "置けていない")
	_all_home(1)


## 右端の札を左端の枠へ、浅い角度で運ぶ。途中の札を持ってはいけない。
func _case_place_far_away() -> void:
	await _set_up(["sand", "sand", "sand", "sand", "sand", "shield"])
	await _drag([_card_at(5), _own(0)])
	await _button(false)
	await _settle()
	_expect(_mine(0) != null and _mine(0).data.id == "shield", "押した札が左端へ出ない")
	_all_home(5)


func _case_place_by_tap() -> void:
	await _set_up(["sand", "shield"])
	await _tap(_card_at(1))
	_expect(_s.selection.is_hand_selection(), "押しても選ばれない")
	await _tap(_own(4))
	await _settle()
	_expect(_mine(4) != null and _mine(4).data.id == "shield", "押して置けていない")
	_all_home(1)


func _case_put_back_by_drag() -> void:
	await _set_up(["sand", "shield"])
	var home := _card_at(0)
	await _drag([home, _own(2), home])
	await _button(false)
	await _settle()
	_expect(_mine(2) == null, "手元へ戻したのに出た")
	_all_home(2)


func _case_put_back_by_right_click() -> void:
	await _set_up(["sand", "shield"])
	await _drag([_card_at(0), _own(2)])
	await _button(true, MOUSE_BUTTON_RIGHT)
	_expect(not _s.selection.carried, "右クリックで離れない")
	await _button(false, MOUSE_BUTTON_RIGHT)
	await _button(false)
	await _settle()
	_expect(_mine(2) == null, "取り消したのに出た")
	_all_home(2)


func _case_place_and_aim() -> void:
	await _set_up(["hammer"], {}, {1: ["tower", 6, 2]})
	await _drag([_card_at(0), _own(3), _foe(1)])
	_expect(_s.selection.is_targeting(), "一筆で狙えない")
	await _button(false)
	await _settle()
	_expect(_mine(3) != null and _theirs(1).health == 2, "置いて狙った1体へ当たらない")
	_all_home(0)


func _case_aim_two_steps() -> void:
	await _set_up(["drain", "sand"], {0: ["tower", 6, 2], 2: ["sand", 4, 1]}, {1: ["tower", 6, 2]})
	var before := _mine(0).health + _mine(0).attack
	await _drag([_card_at(0), _foe(1)])
	await _button(false)
	_expect(_s.selection.is_ally_stage(), "2段目へ進まない")
	await _tap(_own(0))
	await _settle()
	_expect(_mine(0).health + _mine(0).attack > before, "2段目で選んだ駒へ移らない")
	_all_home(1)


func _case_aim_foe_pair() -> void:
	var foes := {0: ["tower", 6, 2], 2: ["tower", 6, 0], 4: ["tower", 6, 1]}
	await _set_up(["infight", "sand"], {}, foes)
	await _drag([_card_at(0), _foe(4)])
	_expect(_s._forecast._changes.is_empty(), "組が決まる前に予測が出る")
	await _button(false)
	_expect(_s.selection.is_ally_stage(), "攻撃される側を聞かない")
	await _move(_foe(2))
	_expect(_s._forecast._changes.size() == 1, "2体目を指しても予測が出ない")
	await _tap(_foe(2))
	await _settle()
	_expect(_theirs(2).health == 5 and _theirs(4).health == 6, "選んだ駒が選んだ駒を攻撃しない")
	_expect(_theirs(0).health == 6, "選んでいない駒が戦った")
	_all_home(1)


func _case_choose_from_grave() -> void:
	var state := await _set_up(["relic", "sand"])
	state.graveyard[_s.my_side] = [CardLibrary.find_by_id("shield")]
	await _drag([_card_at(0), _own(2)])
	await _button(false)
	await _frames(20)
	_expect(_s._pile.visible, "墓地の一覧が開かない")
	_expect(_s._hand.cards.size() == 2, "選ぶ前に札が消えた")
	state.graveyard[_s.my_side] = []


func _case_cast_by_drag() -> void:
	await _set_up(["tempest", "sand"], {}, {1: ["tower", 6, 2], 3: ["tower", 6, 2]})
	await _drag([_card_at(0), _own(2) - Vector2(0.0, 30.0)])
	_expect(_s.selection.armed, "撃てる所まで運んでも構えない")
	await _button(false)
	await _settle()
	_expect(_theirs(1).health == 4 and _theirs(3).health == 4, "砂術が当たらない")
	_all_home(1)


func _pull_down(share: float) -> Vector2:
	var reach := CardMatchPull.REACH_PORTRAIT if _s.layout.portrait else CardMatchPull.REACH
	return Vector2(2.0, reach * share)


func _case_flip_by_pull() -> void:
	await _set_up([], {1: ["sand", 4, 1]})
	await _drag([_own(1), _own(1) + _pull_down(1.1)])
	await _button(false)
	await _settle()
	_expect(_mine(1).health == 1 and _mine(1).attack == 4, "引いて反転できない")


func _case_flip_half_way() -> void:
	await _set_up([], {1: ["sand", 4, 1]})
	await _drag([_own(1), _own(1) + _pull_down(0.5), _own(1)])
	await _button(false)
	await _settle()
	_expect(_mine(1).health == 4, "途中で戻したのに反転した")


func _case_flip_by_button() -> void:
	await _set_up([], {1: ["sand", 4, 1]})
	await _tap(_own(1))
	_expect(_s.selection.is_board_selection(), "駒を選べない")
	await _frames(20)
	var button: Control = _s._flip_button
	_expect(button.visible, "反転のボタンが出ない")
	await _tap(button.get_global_rect().get_center())
	await _settle()
	_expect(_mine(1).attack == 4, "ボタンで反転できない")


## 反転で相手へダメージを与える駒は、3つの返し方のどれでも、砂が届くまで相手のHPを減らして見せない。
func _case_flip_hits_after_flight() -> void:
	var full := MatchState.INITIAL_HP
	for way: String in ["pull", "button", "right"]:
		var state := await _set_up([], {1: ["wheel", 4, 2]})
		match way:
			"pull":
				await _drag([_own(1), _own(1) + _pull_down(1.1)])
				await _button(false)
			"button":
				await _tap(_own(1))
				await _frames(20)
				_s._on_flip_pressed()
			"right":
				_s._flip_right.use_at(_s.my_side, 1)
		_expect(state.hp[MatchState.other_side(_s.my_side)] == full - 2, "反転でダメージが出ない: " + way)
		_expect(_s.strike_busy(), "砂が飛んでいない: " + way)
		_expect(_s.foe_bar._hp.hp == full, "砂が届く前に相手のHPが減って見える: " + way)
		await _settle()
		_expect(_s.foe_bar._hp.hp == full - 2, "砂が届いても相手のHPが減って見えない: " + way)


func _case_attack_by_pull() -> void:
	await _set_up([], {1: ["sand", 5, 2]}, {2: ["tower", 6, 1]})
	await _drag([_own(1), _foe(2)])
	await _button(false)
	await _settle()
	_expect(_theirs(2).health == 4 and _mine(1).health == 4, "引いて攻撃できない")


## 引いている途中で別の窓へ移ったら、離したことにせず、やめる。
func _case_leave_window_while_pulling() -> void:
	await _set_up([], {1: ["sand", 5, 2]}, {2: ["tower", 6, 1]})
	await _drag([_own(1), _foe(2)])
	root.propagate_notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_OUT)
	await _settle()
	_expect(_theirs(2).health == 6 and _mine(1).health == 5, "窓を離れただけで攻撃した")
	_expect(not _s._pull.active() and _s.selection.is_empty(), "窓を離れた後も引いたまま")


func _case_leave_window_while_carrying() -> void:
	await _set_up(["sand", "shield"])
	await _drag([_card_at(0), _own(2)])
	root.propagate_notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_OUT)
	await _settle()
	_expect(_mine(2) == null, "窓を離れただけで札を出した")
	_all_home(2)


## スマホで通知などに指を取られたら、離したことにせず、やめる。
func _case_touch_taken_while_pulling() -> void:
	await _set_up([], {1: ["sand", 5, 2]}, {2: ["tower", 6, 1]})
	await _drag([_own(1), _foe(2)])
	var event := InputEventMouseButton.new()
	event.position = _at
	event.global_position = _at
	event.button_index = MOUSE_BUTTON_LEFT
	event.canceled = true
	_held = false
	root.push_input(event, true)
	await _settle()
	_expect(_theirs(2).health == 6 and _mine(1).health == 5, "指を取られただけで攻撃した")
	_expect(not _s._pull.active() and _s.selection.is_empty(), "指を取られた後も引いたまま")


func _case_attack_face_by_tap() -> void:
	var state := await _set_up([], {1: ["sand", 5, 2]})
	await _tap(_own(1))
	await _tap(_s.foe_bar.get_global_transform() * _s.foe_bar.hp_bar_rect().get_center())
	await _settle()
	var foe := MatchState.other_side(_s.my_side)
	_expect(state.hp[foe] == MatchState.INITIAL_HP - 2, "押して本体を攻撃できない")


func _case_refuse_past_guard() -> void:
	await _set_up([], {1: ["sand", 5, 2]}, {2: ["tower", 6, 1], 4: ["shield", 4, 0]})
	await _drag([_own(1), _foe(2)])
	await _button(false)
	await _settle()
	_expect(_theirs(2).health == 6, "守護を越えて攻撃した")
	_expect(_mine(1).attacks_this_turn == 0, "断られたのに攻撃を使った")


func _case_grain_by_drag() -> void:
	var state := await _set_up([], {}, {2: ["tower", 6, 1]})
	var mark: Control = _s._flip_right._mark
	var from: Vector2 = mark.get_global_rect().get_center()
	await _drag([from, _foe(2)])
	await _button(false)
	await _settle()
	_expect(_theirs(2) != null and _theirs(2).attack == 6, "粒を運んで反転できない")
	_expect(state.flip_right_remaining[_s.my_side] == 1, "反転権が減らない")


func _case_too_little_mana() -> void:
	var state := await _set_up(["tower", "sand"])
	state.mana[_s.my_side] = 0
	_s.refresh()
	await _drag([_card_at(0), _own(2)])
	_expect(not _s.selection.carried, "出せない札を持てた")
	await _button(false)
	await _settle()
	_expect(_mine(2) == null, "マナ無しで出た")
	_all_home(2)


func _case_turn_moves_on_while_holding() -> void:
	await _set_up(["sand", "shield"])
	await _drag([_card_at(0), _own(2)])
	_s._perform(MatchAction.end_turn(_s.my_side))
	await _frames(10)
	_expect(not _s.selection.carried, "手番が移っても札を持っている")
	await _button(false)
	await _settle()
	_expect(_mine(2) == null, "相手の番に出た")


func _case_turn_layout_while_holding() -> void:
	await _set_up(["sand", "shield"])
	var portrait := _s.layout.portrait
	await _drag([_card_at(0), _own(2)])
	_s.apply_orientation(portrait)
	await _frames(4)
	_expect(not _s.selection.carried, "向きを変えても札を持っている")
	await _button(false)
	await _settle()
	_all_home(2)


func _case_nothing_on_foe_turn() -> void:
	var state := await _set_up(["sand", "shield"], {1: ["sand", 4, 1]})
	state.current_turn = MatchState.other_side(_s.my_side)
	_s.refresh()
	await _drag([_card_at(0), _own(3)])
	await _button(false)
	await _drag([_own(1), _own(1) + _pull_down(1.1)])
	await _button(false)
	await _settle()
	_expect(_mine(3) == null and _mine(1).health == 4, "相手の番に動かせた")
	_all_home(2)


# --- ターン終了の前に選ぶ ---------------------------------------------------


func _press_end() -> void:
	await _tap((_s._end_turn_button as Control).get_global_rect().get_center())


func _case_end_turn_asks_target() -> void:
	var mine := {0: ["well", 3, 2], 2: ["sand", 3, 1], 4: ["tower", 6, 2]}
	var state := await _set_up([], mine)
	await _press_end()
	_expect(_s.selection.is_turn_end(), "ウェルの対象を聞かない")
	_expect(state.current_turn == _s.my_side, "選ぶ前にターンが終わった")
	await _press_end()
	_expect(_s.selection.is_turn_end(), "選んでいないのにターンが終わった")
	await _tap(_own(2))
	await _settle()
	_expect(_s.selection.is_empty(), "選んだ後も選択が残る")
	_expect(state.current_turn != _s.my_side, "選んでもターンが終わらない")
	_expect(_mine(2).health == 3 and _mine(4).health == 5, "選んだ駒の体力が増えない")


func _case_end_turn_remembers_target() -> void:
	var mine := {0: ["well", 5, 0], 2: ["sand", 4, 1], 4: ["tower", 6, 2]}
	var state := await _set_up([], mine)
	await _press_end()
	await _tap(_own(2))
	await _settle()
	state.current_turn = _s.my_side
	_s.refresh()
	await _press_end()
	_expect(_s._turn_pick.has_chosen(), "前のターンの対象を選んでいない")
	await _press_end()
	await _settle()
	_expect(state.current_turn != _s.my_side, "もう一度押してもターンが終わらない")
	_expect(_mine(2).health == 4 and _mine(4).health == 4, "前のターンと同じ駒に働かない")


func _case_end_turn_cancelled() -> void:
	var mine := {0: ["well", 3, 2], 2: ["sand", 3, 1], 4: ["tower", 6, 2]}
	var state := await _set_up(["sand"], mine)
	await _press_end()
	await _tap(_foe(1))
	_expect(_s.selection.is_empty(), "他を押しても取り消せない")
	_expect(state.current_turn == _s.my_side, "取り消したのにターンが終わった")
	await _press_end()
	await _drag([_card_at(0), _own(3)])
	await _button(false)
	await _settle()
	_expect(_mine(3) != null, "取り消して続きを指せない")


func _case_end_turn_asks_nobody() -> void:
	var state := await _set_up([], {0: ["well", 3, 2], 2: ["sand", 3, 1]})
	await _press_end()
	await _settle()
	_expect(state.current_turn != _s.my_side, "候補が1体なのに聞いた")
	_expect(_mine(2).health == 3, "1体だけの候補に働かない")
