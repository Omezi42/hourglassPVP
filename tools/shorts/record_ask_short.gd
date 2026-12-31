extends "res://tools/record_pv_vertical.gd"
## 問いから始めるショート(1080x1920・8〜15秒。Architecture.md 10.20節)。最初のコマで問いを出し、指で動かして証拠を見せ、
## 相手のHPが0になったら1秒以内に終わる。題字と読み上げの表記は、画面の下の端へ小さく出しておく。
## 局面・見え方・台本は `ask_lines.json`、カットごとの指の動きはここの `_cut_<カットのid>()`。
##
##   python tools/shorts/make_short.py ask colossus

const FirstMoves := preload("res://tools/shorts/first_moves.gd")
## 1体で戦う問い(colossus・sand)の、自分の駒の枠。
const LONE_SLOT := 3
## 問題集から出す問い(wheel)の、自分のホイールとシールド、相手のガードの枠。
const WHEEL_SLOT := 1
const OWN_SHIELD_SLOT := 5
const FOE_GUARD_SLOT := 2
const ANSWER_HEAD := "正解は\nこの5手"
## 決着の映し方。大きくした見出しの下へ相手のHPを下げ、駒は端の表記に掛けない。
const LAST_SHOT := Vector3(360.0, 586.0, 1.1)
## 問いのあいだは、少し寄った所からゆっくり引く。
const FIRST_SHOT := Vector3(360.0, 620.0, 1.04)
const FIRST_SECONDS := 2.4
## ターン終了を押す長さ。
const TAP := 0.1

## 数字に「攻撃力」「体力」を添えておく駒。
var _tagged: CardView


func _prepare() -> void:
	ink.signed = true
	await _prepare_match()
	_enter_match()
	ink.hp_alpha = 1.0 if script_data["view"].get("hp", true) else 0.0


func _process(delta: float) -> void:
	super._process(delta)
	if _tagged == null:
		return
	if match_screen.strike_busy():
		ink.tags = []
	else:
		_tag_stats(_tagged)


func _untag() -> void:
	_tagged = null
	ink.tags = []


func _match_layout() -> ShortLayout:
	var view: Dictionary = script_data["view"]
	var made := super._match_layout()
	made.own_slots = view["own_slots"]
	made.foe_slots = view["foe_slots"]
	made.own_foot = Vector2(view["own_foot"][0], view["own_foot"][1])
	made.foe_foot = Vector2(view["foe_foot"][0], view["foe_foot"][1])
	made.own_pitch = view["pitch"]
	made.piece_scale = view["scale"]
	made.foe_pitch = view.get("foe_pitch", made.foe_pitch)
	made.foe_scale = view.get("foe_scale", 0.0)
	made.stat_scale = view.get("stat_scale", made.stat_scale)
	made.hand_scale *= float(view.get("hand_scale", 1.0))
	return made


func _shots() -> Dictionary:
	return SHOTS.merged({"last": LAST_SHOT})


func _dress_match() -> void:
	_place_bands()
	_hide_empty(match_screen._foe_slots, layout.foe_slots)
	_hide_empty(match_screen._own_slots, layout.own_slots)
	match_screen._stage.rail.visible = script_data["view"]["rail"]
	# 相手のHPに触れない問いでは、帯を出さずに駒を大きくする。
	var shows_hp: bool = script_data["view"].get("hp", true)
	match_screen._foe_bar.modulate.a = 1.0 if shows_hp else 0.0
	match_screen._hand.visible = not match_screen.state.hand[MINE].is_empty()


func _fill_board(state: MatchState) -> void:
	var source: Dictionary = script_data
	if script_data.has("puzzle"):
		source = FirstMoves.book()[int(script_data["puzzle"]) - 1]
	var stage := PuzzleStageData.from_dict(source["stage"], "ask")
	PuzzleSolver._place(state, MINE, stage.own_units)
	PuzzleSolver._place(state, FOE, stage.foe_units)
	state.hand[FOE] = []
	state.hand[MINE] = stage.hand_ids.map(
		func(id: String) -> CardData: return CardLibrary.find_by_id(id)
	)
	state.mana[MINE] = stage.mana
	state.max_mana[MINE] = stage.mana
	state.hp[FOE] = stage.foe_hp
	state.hp[MINE] = stage.own_hp
	state.current_turn = MINE


## 問いを出して撮り始める。
func _ask(index: int, at: float) -> void:
	_open(index)
	_frame(FIRST_SHOT)
	await _warm_up()
	_roll(at)
	_look("board", FIRST_SECONDS)


# --- 指の動き ---------------------------------------------------------------------


## いまの場所を押して `to` まで引き、`until_at` に離す。
func _pull(to: Vector2, seconds: float, until_at: float) -> void:
	finger.press()
	await finger.glide(to, seconds)
	await until(until_at)
	finger.release()
	finger.leave()


## 相手のHPを攻撃して、当たるまで待つ。`left` は当たった後に残るはずのHP。
func _strike_face(seconds: float, release_at: float, left: int) -> void:
	await _pull(_foe_hp(), seconds, release_at)
	await _expect(left)


## 相手のHPが `left` になるまで待つ。実際の結果が台本と違うときは撮影をやめる。
func _expect(left: int) -> void:
	var real: int = match_screen.state.hp[FOE]
	if real != left:
		abort("相手のHPが台本と違います: 台本 %d / 実際 %d" % [left, real])
	await until_foe_hp(real)


## 画面に出す数が、対局の状態と同じかを確かめる。違うときは撮影をやめる。
func _check(what: String, told: int, real: int) -> void:
	if told != real:
		abort("%sが台本と違います: 台本 %d / 実際 %d" % [what, told, real])


func _unit(side: int, slot: int) -> CardInstance:
	return match_screen.state.board[side][slot]


## 局面の写しで手を続けて指した結果(使い終えたら `free()`)。
func _imagine(actions: Array) -> MatchState:
	var now := PuzzleSolver.clone(match_screen.state)
	for action: Dictionary in actions:
		MatchAction.apply(now, action)
	return now


## 自分の駒を手前へ引いて返す。
func _turn_over(slot: int, seconds: float, release_at: float) -> void:
	await _pull(_body(false, slot) + Vector2(0.0, PULL), seconds, release_at)


# --- colossus: 攻撃力1でHP8を倒せる? -------------------------------------------------------


func _cut_colossus_ask(index: int, at: float) -> void:
	_tagged = view_at(MINE, LONE_SLOT)
	await _ask(index, at)
	await until(at + 1.4)
	finger.appear(_body(false, LONE_SLOT))
	await until(at + 1.65)
	finger.press()
	await finger.glide(_foe_hp(), 0.75)


## 相手のHPの上で止める。残る数は、この攻撃を局面の写しで実際に進めて確かめる。
func _cut_colossus_left(index: int, _at: float) -> void:
	_open(index)
	var after := PuzzleSolver.step(match_screen.state, MatchAction.attack(MINE, LONE_SLOT, -1))
	if not "残り%d" % after.hp[FOE] in _cuts[index]["head"]:
		abort("残る数が見出しと違います: %d" % after.hp[FOE])
	after.free()


## 指を離さずに戻し、そのまま手前へ引いて返す。
func _cut_colossus_turn(index: int, at: float) -> void:
	_open(index)
	await finger.glide(_body(false, LONE_SLOT) + Vector2(0.0, PULL), 1.15)
	await until(at + 1.35)
	finger.release()
	finger.leave()


func _cut_colossus_hit(index: int, at: float) -> void:
	_untag()
	finger.appear(_body(false, LONE_SLOT))
	_look("last", 0.9)
	await until(at + 0.2)
	await _strike_face(0.5, at + 0.95, 0)
	_snap_head(_cuts[index])


# --- sand: 砕ける前にHP10を削れる? ------------------------------------------------------


func _cut_sand_ask(index: int, at: float) -> void:
	_tagged = view_at(MINE, LONE_SLOT)
	await _ask(index, at)


func _cut_sand_one(index: int, at: float) -> void:
	await _round(index, at, 1.15, 9)


func _cut_sand_two(index: int, at: float) -> void:
	await _round(index, at, 0.9, 7)


func _cut_sand_three(index: int, at: float) -> void:
	await _round(index, at, 0.8, 4)


## 残り1粒。言い終わりまで狙ったまま止める。
func _cut_sand_wait(index: int, at: float) -> void:
	_open(index)
	await _end_turn(at, 0.8)
	_untag()
	finger.press()
	_look("last", 1.4)
	await finger.glide(_foe_hp(), 0.7)


func _cut_sand_four(index: int, _at: float) -> void:
	_speak(index)
	finger.release()
	finger.leave()
	await _expect(0)
	_snap_head(_cuts[index])


## ターンを終えて砂を1粒落とし、増えた攻撃力で殴る。`pace` は動きの長さの倍率。
func _round(index: int, at: float, pace: float, left: int) -> void:
	_speak(index)
	await _end_turn(at, pace)
	await _strike_face(0.5 * pace, at + 1.45 * pace, left)
	_snap_head(_cuts[index])


## 「ターン終了」を押し、駒の上へ指を戻す。相手は何もせずに手番を返す。
func _end_turn(at: float, pace: float) -> void:
	finger.appear(match_screen._end_turn_button.get_global_rect().get_center())
	await until(at + 0.1)
	finger.press()
	await wait(TAP)
	finger.release()
	await get_tree().process_frame
	if match_screen.state.current_turn == FOE:
		perform(MatchAction.end_turn(FOE))
	await finger.glide(_body(false, LONE_SLOT), 0.35 * pace)
	await wait(0.2 * pace)


# --- wheel: 1000回に1回も勝てない盤面 -----------------------------------------------------


func _cut_wheel_ask(index: int, at: float) -> void:
	await _ask(index, at)
	await until(_end_of("wheel_ask") - 0.4)
	finger.appear(_body(false, OWN_SHIELD_SLOT))


## 外れの1手目。残る数は `puzzle_choices.gd` の総当たりで確かめたもの。
func _cut_wheel_miss(index: int, at: float) -> void:
	_open(index)
	var grab := _body(false, OWN_SHIELD_SLOT)
	await until(at + 0.2)
	await _pull(grab + Vector2(0.0, PULL), 0.8, at + 1.15)


## 盤面を最初に戻して、正解の1手目。
func _cut_wheel_first(index: int, at: float) -> void:
	_stand_match()
	headline(ANSWER_HEAD)
	_speak(index)
	var grab := _body(false, WHEEL_SLOT)
	finger.appear(grab)
	await until(at + 0.35)
	await _pull(grab + Vector2(0.0, PULL), 0.6, at + 1.05)
	await _expect(6)
	_snap_head(_cuts[index])


func _cut_wheel_again(index: int, at: float) -> void:
	await _spend_right(index, at, 4)


func _cut_wheel_more(index: int, at: float) -> void:
	await _spend_right(index, at, 2)


func _spend_right(index: int, at: float, left: int) -> void:
	_speak(index)
	finger.appear(_grain())
	await until(at + 0.15)
	await _pull(_body(false, WHEEL_SLOT), 0.4, at + 0.6)
	await _expect(left)
	_snap_head(_cuts[index])


func _cut_wheel_guard(index: int, at: float) -> void:
	_open(index)
	var grab := _body(false, WHEEL_SLOT)
	finger.appear(grab)
	await until(at + 0.15)
	await _pull(_body(true, FOE_GUARD_SLOT), 0.4, at + 0.65)


func _cut_wheel_last(index: int, at: float) -> void:
	_speak(index)
	finger.appear(_body(false, OWN_SHIELD_SLOT))
	_look("last", 0.9)
	await until(at + 0.15)
	await _strike_face(0.45, at + 0.75, 0)
	_snap_head(_cuts[index])


# --- endure: 体力1で攻撃力6に耐えられる? ----------------------------------------------------


func _cut_endure_ask(index: int, at: float) -> void:
	_tagged = view_at(MINE, LONE_SLOT)
	await _ask(index, at)
	await until(_end_of("endure_ask") - 0.4)
	finger.appear(_body(false, LONE_SLOT))


func _cut_endure_turn(index: int, at: float) -> void:
	_open(index)
	await until(at + 0.1)
	await _turn_over(LONE_SLOT, 0.8, at + 1.05)
	_check("返した後の体力", 8, _unit(MINE, LONE_SLOT).health)


func _cut_endure_end(index: int, at: float) -> void:
	_open(index)
	finger.appear(match_screen._end_turn_button.get_global_rect().get_center())
	await until(at + 0.4)
	finger.press()
	await wait(TAP)
	finger.release()
	finger.leave()
	await get_tree().process_frame
	_check("落ちた後の体力", 7, _unit(MINE, LONE_SLOT).health)


## 相手が殴ってくる。耐えたことと、相手が砕けたことを確かめる。
func _cut_endure_hit(index: int, _at: float) -> void:
	_untag()
	_speak(index)
	perform(MatchAction.attack(FOE, FOE_GUARD_SLOT, LONE_SLOT))
	_check("残る体力", 1, _unit(MINE, LONE_SLOT).health)
	_check("相手の駒の数", 0, _standing(FOE))
	await settle()
	_snap_head(_cuts[index])
	_tagged = view_at(MINE, LONE_SLOT)


func _standing(side: int) -> int:
	return MatchState.BOARD_SIZE - match_screen.state.board[side].count(null)


# --- wall: 体力11を1手で砕ける? ---------------------------------------------------------


func _cut_wall_ask(index: int, at: float) -> void:
	_tagged = view_at(FOE, FOE_GUARD_SLOT)
	await _ask(index, at)
	await until(at + 1.5)
	finger.appear(_body(false, LONE_SLOT))
	await until(at + 1.75)
	finger.press()
	await finger.glide(_body(true, FOE_GUARD_SLOT), 0.75)


## 相手の上で止める。残る体力は、この攻撃を局面の写しで進めて確かめる。
func _cut_wall_left(index: int, at: float) -> void:
	_open(index)
	var after := _imagine([MatchAction.attack(MINE, LONE_SLOT, FOE_GUARD_SLOT)])
	_check("殴った後の体力", 8, after.board[FOE][FOE_GUARD_SLOT].health)
	after.free()
	await until(at + 1.0)
	await finger.glide(_body(false, LONE_SLOT), 0.4)
	finger.release()
	finger.leave()


## 反転権の粒を相手へ落とす。言い終わりまで、落とさずに待つ。
func _cut_wall_flip(index: int, at: float) -> void:
	_open(index)
	finger.appear(_grain())
	await until(at + 0.25)
	await _pull(_body(true, FOE_GUARD_SLOT), 0.8, at + 2.5)
	_untag()
	_check("相手の駒の数", 0, _standing(FOE))


func _cut_wall_break(index: int, _at: float) -> void:
	_speak(index)
	_snap_head(_cuts[index])


# --- crescendo: 2ダメージでHP7を倒せる? -----------------------------------------------------


func _cut_crescendo_ask(index: int, at: float) -> void:
	await _ask(index, at)
	await until(_end_of("crescendo_ask") - 0.35)
	finger.appear(_body(false, LONE_SLOT))


func _cut_crescendo_swap(index: int, at: float) -> void:
	_open(index)
	await until(at + 0.1)
	await _turn_over(LONE_SLOT, 0.6, at + 0.85)


func _cut_crescendo_one(index: int, _at: float) -> void:
	_tell_damage(index)
	finger.appear(_body(false, WHEEL_SLOT))


func _cut_crescendo_two(index: int, at: float) -> void:
	await _turn_over(WHEEL_SLOT, 0.4, at + 0.45)
	_tell_damage(index)
	finger.appear(_body(false, OWN_SHIELD_SLOT))


func _cut_crescendo_three(index: int, at: float) -> void:
	await until(at + 0.05)
	await _turn_over(OWN_SHIELD_SLOT, 0.4, at + 0.5)
	_tell_damage(index)


func _cut_crescendo_four(index: int, at: float) -> void:
	_speak(index)
	await _grain_to(LONE_SLOT, at)
	_tell_damage(index)


func _cut_crescendo_five(index: int, at: float) -> void:
	await _grain_to(OWN_SHIELD_SLOT, at)
	_tell_damage(index)


func _grain_to(slot: int, at: float) -> void:
	finger.appear(_grain())
	await until(at + 0.1)
	await _pull(_body(false, slot), 0.4, at + 0.55)


## いま使うと何ダメージかを局面の写しで確かめてから、見出しに出す。
func _tell_damage(index: int) -> void:
	var after := _imagine([MatchAction.cast(MINE, 0)])
	var damage: int = match_screen.state.hp[FOE] - after.hp[FOE]
	after.free()
	if not "%dダメージ" % damage in _cuts[index]["head"]:
		abort("カードのダメージが見出しと違います: %d" % damage)
	_snap_head(_cuts[index])


func _cut_crescendo_cast(index: int, at: float) -> void:
	_speak(index)
	finger.appear(match_screen.hand_card_center(0))
	_look("last", 0.9)
	await until(at + 0.2)
	await _pull(Vector2(360.0, 720.0), 0.45, at + 0.7)
	await _expect(0)
	_snap_head(_cuts[index])


# --- nova: 攻撃力0で6体を砕ける? --------------------------------------------------------


func _cut_nova_ask(index: int, at: float) -> void:
	_tagged = view_at(MINE, LONE_SLOT)
	await _ask(index, at)
	await until(_end_of("nova_ask") - 0.35)
	finger.appear(_body(false, LONE_SLOT))


func _cut_nova_turn(index: int, at: float) -> void:
	_open(index)
	await until(at + 0.1)
	await _turn_over(LONE_SLOT, 0.9, at + 1.5)
	_untag()
	_check("相手の駒の数", 0, _standing(FOE))
	_check("自分の駒の数", 0, _standing(MINE))


func _cut_nova_boom(index: int, _at: float) -> void:
	_speak(index)
	_snap_head(_cuts[index])


# --- three: どれを返せばHP14を倒せる? ------------------------------------------------------


func _cut_three_ask(index: int, at: float) -> void:
	await _ask(index, at)


## 外れ。3体とも返し、そのまま3体で攻撃した結果を局面の写しで確かめる。
func _cut_three_miss(index: int, _at: float) -> void:
	headline("体力と攻撃力が\n入れ替わる")
	_open(index)
	var slots := [WHEEL_SLOT, LONE_SLOT, OWN_SHIELD_SLOT]
	for slot: int in slots:
		perform(MatchAction.flip(MINE, slot))
		await wait(0.14)
	var after := _imagine(
		slots.map(func(slot: int) -> Dictionary: return MatchAction.attack(MINE, slot, -1))
	)
	_check("3体とも返した残り", 3, after.hp[FOE])
	after.free()


func _cut_three_left(index: int, at: float) -> void:
	_stand_match()
	_open(index)
	finger.appear(_body(false, WHEEL_SLOT))
	await until(at + 0.4)
	await _turn_over(WHEEL_SLOT, 0.55, at + 1.05)


func _cut_three_right(_index: int, at: float) -> void:
	finger.appear(_body(false, OWN_SHIELD_SLOT))
	await until(at + 0.2)
	await _turn_over(OWN_SHIELD_SLOT, 0.55, at + 0.85)


func _cut_three_one(index: int, at: float) -> void:
	await _three_strike(index, at, WHEEL_SLOT, 10)


func _cut_three_two(index: int, at: float) -> void:
	await _three_strike(index, at, LONE_SLOT, 5)


func _cut_three_last(index: int, at: float) -> void:
	_look("last", 0.9)
	await _three_strike(index, at, OWN_SHIELD_SLOT, 0)


func _three_strike(index: int, at: float, slot: int, left: int) -> void:
	_speak(index)
	finger.appear(_body(false, slot))
	await until(at + 0.1)
	await _strike_face(0.4, at + 0.55, left)
	_snap_head(_cuts[index])


# --- aeon: 守護が3体 いま勝てる? ---------------------------------------------------------


func _cut_aeon_ask(index: int, at: float) -> void:
	_tagged = view_at(MINE, WHEEL_SLOT)
	await _ask(index, at)
	await until(_end_of("aeon_ask") - 0.35)
	finger.appear(match_screen.hand_card_center(0))


## 運ぶ札が数字の名前に重なるため、出し終えるまで名前を消しておく。
func _cut_aeon_play(index: int, at: float) -> void:
	_open(index)
	_untag()
	await until(at + 0.1)
	await _pull(_body(false, LONE_SLOT), 0.9, at + 1.2)
	_check("相手の駒の数", 0, _standing(FOE))


func _cut_aeon_zero(index: int, _at: float) -> void:
	_open(index)
	_tagged = view_at(MINE, WHEEL_SLOT)


func _cut_aeon_nine(index: int, _at: float) -> void:
	_check("自分の攻撃力", 9, _unit(MINE, WHEEL_SLOT).attack)
	_open(index)
	finger.appear(_body(false, WHEEL_SLOT))


func _cut_aeon_hit(index: int, at: float) -> void:
	_untag()
	_look("last", 0.9)
	await _strike_face(0.5, at + 0.6, 0)
	_snap_head(_cuts[index])
