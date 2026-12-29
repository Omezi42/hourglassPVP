class_name LessonStage
extends Control
## 遊び方の見本(GameDesign.md 16章 / Architecture.md 10.6節)。砂丘の上に本物の駒(`CardView`)を大きく立て、
## 対局と同じ動きと砂粒で、ページの中身を1度やって見せる。
##
## 押しても乗せても反応しない。対局と同じ見た目なので、押せそうに見えて押せないことを避けるため。

enum Act { READ, DROP, FLIP, FLIP_RIGHT, PLAY, STRIKE, COMPARE, WORDS, BOARD, REDRAW, WIN }

## 遊び方の地形の姿。
const POSE := "lesson"

## 動かない見本。「もう一度見る」を出さない。
const STILL: Array[Act] = [Act.READ, Act.WORDS, Act.BOARD]
## 立ってから動き出すまで・1手ごとの間・砕けてから立ち直るまで。
const LEAD_SECONDS := 0.85
const BEAT_SECONDS := 1.0
const AGAIN_SECONDS := 1.2
## 前の見本が砂へ沈む秒数と、次が立ち始めるまで。
const SINK_SECONDS := 0.16
const CARD_SECONDS := 0.30
const CARD_STAGGER := 0.05
const CARD_POUR := 90
const CARD_POUR_SECONDS := 0.42
const FALLS := 2
## 「勝ち方」の、飛び込んで戻るまでと、砂が落ちてから次に飛び込むまで。
const BLOW_SECONDS := 1.05
const REST_SECONDS := 0.8
## 指で送られて立ったページが、動き出すまで。
const PULLED_LEAD_SECONDS := 0.5
## 横に引かれて沈むとき、数字の円・くぼみ・器・添え字が消える沈み具合。
const MARKS_GONE := 0.3
const SMALLEST := 0.01
const HOLLOW_FADE := Vector2(0.3, 0.8)
const GLASS_FADE := Vector2(0.6, 1.0)
const NOTES_FADE := 3.0
const CARD_LAG := 0.08
const BOARD_SINK := 46.0
## 2体のときに、名前の代わりに書く字。
const CAPTIONS := {
	Act.FLIP_RIGHT: ["自分", "相手"],
	Act.STRIKE: ["自分", "相手"],
	Act.COMPARE: ["落ちる", "消える"],
}
const HEALTH := "体力"
const ATTACK := "攻撃力"
## 引き出し線。足元から見た上の砂と下の砂の高さ(器の高さに対する比)と、線の始まり。
const READ_AT := Vector2(0.60, 0.17)
const LEAD_FROM := 0.05
const DOT := 5.0
const LINE := 2.5
## 盤面を見せるページで寄る上限。まわりの盤面も見えるように、「画面の見かた」より引いておく。
const BOARD_CLOSEST := 0.72
const BOARD_DIM := 0.40

var _plan := Plan.new()
var _page := {}
var _generation := 0
## 横に引かれているあいだは、次の手を指さずに待つ。
var _held := false
## いまの見本が、手を指し始めたか。
var _begun := false
## 次のページとして先に組み、隠してある。
var _kept := false
## 札を置く所(砂の下へ送った札は、その下)と、そこへ動かしている最中の手。
var _homes: Dictionary[CardTile, Vector2] = {}
var _moves: Dictionary[CardTile, Tween] = {}
var _floor := Control.new()
var _tools := Land.new()
var _foe_hp := FoeHpDisc.new()
var _glasses: Array[CardView] = []
var _cards: Array[CardTile] = []
var _notes := PaintedShape.new(_paint_notes)
var _board := GuideBoard.new()
var _scenes := {"coin": GuideScene.second_turn()}


## 日へ飛び込む道の途中は空なので、跡は砂の上だけに残す。
class Land:
	extends SandStage
	var horizon := 0.0

	func ground_at(y: float) -> SandGround:
		return own if y >= horizon else null


class Plan:
	extends RefCounted
	## 1体のときと2体のときの、足元と倍率。
	var one := Vector2(300.0, 440.0)
	var one_scale := 2.0
	var pair: Array[Vector2] = [Vector2(184.0, 440.0), Vector2(470.0, 440.0)]
	var pair_scale := 1.6
	## 「勝ち方」の、日の手前に立つ1体。
	var striker := Vector2(108.0, 446.0)
	var striker_scale := 1.2
	var foe_hp := FoeHpDisc.Plan.new()
	## 名前の字の大きさと、数字の円の半径の比。
	var name_px := 21.0
	var stat_scale := 1.0
	## 引き出し線の終わり(器の高さに対する比)と、添える字と数字。
	var lead_to := 0.60
	var note_px := 22
	var number_px := 46
	var number_drop := 16.0
	## 4枚の札。左上と、1単位の大きさと、間。
	var cards := Vector2(56.0, 196.0)
	var card_unit := 1.18
	var card_gap := 14.0
	## 1枚だけ掲げる札の大きさ。
	var lone_unit := 1.7
	## 沈んだ札が隠れる高さ。
	var under := 300.0
	var board := Rect2(56.0, 104.0, 600.0, 337.5)


static func portrait_plan() -> Plan:
	var plan := Plan.new()
	plan.one = Vector2(360.0, 796.0)
	plan.one_scale = 2.35
	plan.pair = [Vector2(188.0, 796.0), Vector2(532.0, 796.0)]
	plan.pair_scale = 1.9
	plan.striker = Vector2(118.0, 806.0)
	plan.striker_scale = 1.5
	plan.foe_hp = FoeHpDisc.portrait_plan()
	plan.name_px = 26.0
	plan.lead_to = 0.47
	plan.note_px = 27
	plan.number_px = 58
	plan.number_drop = 20.0
	plan.cards = Vector2(24.0, 520.0)
	plan.card_unit = 1.34
	plan.card_gap = 13.0
	plan.lone_unit = 2.0
	plan.under = 420.0
	plan.board = Rect2(24.0, 430.0, 672.0, 400.0)
	return plan


func _init() -> void:
	anchor_right = 1.0
	anchor_bottom = 1.0
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	mouse_behavior_recursive = Control.MOUSE_BEHAVIOR_DISABLED
	_floor.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tools.grains = SandGrains.new()
	_tools.traces = SandTraces.new()
	_tools.grave = _rest_of
	_board.visible = false
	_board.closest = BOARD_CLOSEST
	_board.dim = BOARD_DIM
	for part: CanvasItem in [_board, _foe_hp, _floor, _tools.traces, _notes, _tools.grains]:
		add_child(part)


## 向きと砂の色を替える。見本は次の `show_page()` が組み直す。
func arrange(plan: Plan, ground: SandGround) -> void:
	_plan = plan
	_tools.own = ground
	_tools.foe = ground
	_tools.horizon = SandLand.pose(POSE).horizon
	_foe_hp.plan = plan.foe_hp
	_board.position = plan.board.position
	_board.custom_minimum_size = plan.board.size
	_board.size = plan.board.size


## ページの見本に替えて、1度やって見せる。`lively` なら、いまの見本が砂へ沈んでから次が立つ。
func show_page(page: Dictionary, lively: bool) -> void:
	_page = page
	_held = false
	if is_visible_in_tree():
		_start(lively)


func replay() -> void:
	_held = false
	_start(true)


## 横に引いて見えてくる見本を、動かさずに組んでおく。沈み具合は `sink()`、動き出しは `go_on()` で決める。
func prepare(page: Dictionary) -> void:
	var made := _kept and _page == page
	_page = {}
	visible = true
	_page = page
	_held = true
	_kept = false
	if not made:
		_start(false)


## 組んだ見本を、片付けずに隠しておく。
func keep() -> void:
	_kept = true
	visible = false


## 隠しておいた見本を片付ける。
func discard() -> void:
	if _kept:
		_kept = false
		_generation += 1
		_clear(false)


## 横に引かれ始めた。指している途中の手は終わらせ、次の手は `go_on()` まで待つ。
func hold() -> void:
	if _held:
		return
	_held = true
	for view in _glasses:
		if view.motion.rising():
			view.motion.stop()
	for tween: Tween in _moves.values():
		tween.kill()
	_moves.clear()


## 引かれた動きが終わった。待たせていた手を指す。
func go_on() -> void:
	_held = false
	if moves() and not _begun and is_visible_in_tree():
		_run(_generation, PULLED_LEAD_SECONDS - LEAD_SECONDS)


## 沈み具合(0 = 立っている、1 = 砂の下)。
func sink(gone: float) -> void:
	for view in _glasses:
		view.modulate.a = 1.0 - smoothstep(GLASS_FADE.x, GLASS_FADE.y, gone)
		view.feet.layer.modulate.a = 1.0 - smoothstep(HOLLOW_FADE.x, HOLLOW_FADE.y, gone)
		if view.stands() and view.visible:
			view.art_layer.rise = 1.0 - gone
			view.feet.grow(1.0 - gone)
			for mark: CardStatMark in [view.stats._attack_mark, view.stats._health_mark]:
				mark.visible = gone < MARKS_GONE
				mark.scale = Vector2.ONE * maxf(1.0 - gone / MARKS_GONE, SMALLEST)
	for i in _cards.size():
		var late := clampf(gone * (1.0 + CARD_LAG * (_cards.size() - 1)) - CARD_LAG * i, 0.0, 1.0)
		var tile := _cards[i]
		tile.position.y = _homes[tile].y + _plan.under * late * late
	_board.modulate.a = 1.0 - gone
	_board.position.y = _plan.board.position.y + BOARD_SINK * gone
	_notes.modulate.a = 1.0 - minf(gone * NOTES_FADE, 1.0)
	_foe_hp.fade(_notes.modulate.a if _page["act"] == Act.WIN else 0.0)


## 指で送られて立ちきった器の足元から、砂が跳ねる。
func touch_down() -> void:
	for i in _glasses.size():
		var view := _glasses[i]
		if view.visible and view.stands():
			var tall := CardView.BOARD_ART_SIDE * view.base_scale
			GlassSwing.kick(_tools.grains, _foot_of(i, _glasses.size()), tall)


## 動く見本か。
func moves() -> bool:
	return not STILL.has(_page["act"])


func _notification(what: int) -> void:
	if what != NOTIFICATION_VISIBILITY_CHANGED or _page.is_empty() or _kept:
		return
	if is_visible_in_tree():
		_start(false)
	else:
		_generation += 1
		_clear(false)


func _start(lively: bool) -> void:
	_generation += 1
	_begun = false
	_clear(lively)
	_board.modulate.a = 1.0
	_board.position = _plan.board.position
	_notes.modulate.a = 1.0
	_board.visible = _page["act"] == Act.BOARD
	_notes.repaint()
	if _page["act"] == Act.WIN:
		_foe_hp.appear(lively)
	else:
		_foe_hp.leave(lively)
	if _board.visible:
		_board.show_part(_scenes[_page["board"]], _page["board"], false)
		return
	var from := SINK_SECONDS if lively else 0.0
	if _page.has("cards"):
		_deal(from)
	else:
		_stand_all(from, lively)
	if moves() and not _held:
		_run(_generation, from)


# --- 立てる・片付ける --------------------------------------------------------


func _stand_all(from: float, lively: bool) -> void:
	var units: Array = _page["glasses"]
	var playing: bool = _page["act"] == Act.PLAY
	for i in units.size():
		var foot := _foot_of(i, units.size())
		var view := _make_glass(foot, _zoom_of(units.size()))
		if CAPTIONS.has(_page["act"]):
			view.caption = CAPTIONS[_page["act"]][i]
		var unit := _unit_of(units[i])
		unit.summoned_this_turn = playing
		view.show_unit(unit)
		if playing:
			view.visible = false
			view.feet.layer.visible = false
		elif lively:
			view.motion.play_land(CardUnitFx.weight_for_cost(view.card.cost), 1.0, from)
	if playing:
		_deal_one(from)


func _foot_of(at: int, count: int) -> Vector2:
	if _page["act"] == Act.WIN:
		return _plan.striker
	return _plan.one if count == 1 else _plan.pair[at]


func _zoom_of(count: int) -> float:
	if _page["act"] == Act.WIN:
		return _plan.striker_scale
	return _plan.one_scale if count == 1 else _plan.pair_scale


func _make_glass(foot: Vector2, zoom: float) -> CardView:
	var view := CardView.new()
	view.mode = CardView.Mode.BOARD
	add_child(view)
	move_child(_tools.grains, -1)
	view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var half := CardView.BOARD_SIZE_PX * 0.5
	var at_foot := Vector2(half.x, CardView.FOOT_Y)
	view.pivot_offset = half
	view.position = foot - half - (at_foot - half) * zoom
	view.base_scale = zoom
	view.stat_scale = _plan.stat_scale
	view.label_scale = _plan.name_px / CardViewText.NAME_FONT_SIZE / zoom
	view.note_hidden = true
	view.stage = _tools
	view.ground = _tools.own
	view.feet.lay_floor(_floor)
	_glasses.append(view)
	return view


static func _unit_of(entry: Array) -> CardInstance:
	var unit := CardInstance.new(CardLibrary.find_by_id(entry[0]))
	unit.health = entry[1]
	unit.attack = entry[2]
	unit.summoned_this_turn = false
	return unit


func _clear(lively: bool) -> void:
	for view in _glasses:
		if lively and view.stands() and view.visible:
			_sink(view)
		else:
			_drop(view)
	_glasses.clear()
	for tile in _cards:
		if lively:
			_send_under(tile, 0.0).tween_callback(tile.queue_free)
		else:
			tile.queue_free()
	_cards.clear()
	_homes.clear()
	_moves.clear()
	_tools.traces.clear()
	if not lively:
		_tools.grains.clear()


func _sink(view: CardView) -> void:
	view.stats.tuck()
	var tween := view.create_tween().set_parallel()
	tween.set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_CUBIC)
	tween.tween_property(view.art_layer, "rise", 0.0, SINK_SECONDS)
	tween.tween_property(view, "modulate:a", 0.0, SINK_SECONDS)
	tween.tween_method(view.feet.grow, 1.0, 0.0, SINK_SECONDS)
	tween.chain().tween_callback(_drop.bind(view))


## くぼみの層は `_floor` へ移してあるので、駒と一緒に消す。
func _drop(view: CardView) -> void:
	view.motion.stop()
	view.feet.layer.queue_free()
	view.queue_free()


## 砕けた砂は、器の立っていた砂へ戻る。
func _rest_of(_foe_side: bool) -> Vector2:
	return _plan.one


# --- 札 -----------------------------------------------------------------


func _tile(id: String, at: Vector2, unit: float) -> CardTile:
	var tile := CardTile.new()
	tile.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(tile)
	move_child(_tools.grains, -1)
	tile.show_card(CardLibrary.find_by_id(id), unit)
	_put(tile, at)
	_cards.append(tile)
	return tile


func _put(tile: CardTile, at: Vector2) -> void:
	tile.position = at
	_homes[tile] = at


func _place_of(index: int) -> Vector2:
	var step := CardFaceInk.WIDTH * _plan.card_unit + _plan.card_gap
	return _plan.cards + Vector2(step * index, 0.0)


func _deal(from: float) -> void:
	var ids: Array = _page["cards"]
	for i in ids.size():
		_bring_up(_tile(ids[i], _place_of(i), _plan.card_unit), from + CARD_STAGGER * i)


## 場に出すページの1枚。器の立つ所の上に掲げる。
func _deal_one(from: float) -> void:
	var tile := _tile(_page["glasses"][0][0], Vector2.ZERO, _plan.lone_unit)
	var center := _plan.one - Vector2(0.0, CardView.BOARD_ART_SIDE * _plan.one_scale * 0.52)
	_put(tile, center - tile.size * 0.5)
	_bring_up(tile, from)


## 手前の砂の中から持ち上がる。引かれて出てくる札は、指が持ち上げる(`sink()`)。
func _bring_up(tile: CardTile, wait: float) -> void:
	if _held:
		return
	var home := _homes[tile]
	tile.position.y += _plan.under
	var tween := tile.create_tween()
	tween.tween_interval(maxf(wait, 0.001))
	tween.set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	tween.tween_property(tile, "position", home, CARD_SECONDS)
	_moves[tile] = tween


func _send_under(tile: CardTile, wait: float) -> Tween:
	var tween := tile.create_tween()
	tween.tween_interval(maxf(wait, 0.001))
	tween.set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_CUBIC)
	tween.tween_property(tile, "position:y", tile.position.y + _plan.under, CARD_SECONDS)
	return tween


# --- 1度やって見せる -------------------------------------------------------


## 待つたびに世代を確かめ、ページが替わっていたら古い手を続けない。横に引かれているあいだは、戻るまで待つ。
func _wait(seconds: float, generation: int) -> bool:
	await get_tree().create_timer(seconds).timeout
	while _held and generation == _generation and is_inside_tree():
		await get_tree().process_frame
	return generation == _generation and is_inside_tree()


func _run(generation: int, from: float) -> void:
	_begun = true
	if not await _wait(from + LEAD_SECONDS, generation):
		return
	match _page["act"]:
		Act.DROP:
			await _fall_to_the_end(generation)
		Act.FLIP:
			_flip(_glasses[0])
		Act.FLIP_RIGHT:
			_flip(_glasses[1])
			if await _wait(BEAT_SECONDS, generation):
				_strike(_glasses[0], _glasses[1])
		Act.PLAY:
			await _put_down(generation)
		Act.STRIKE:
			_strike(_glasses[0], _glasses[1])
		Act.COMPARE:
			await _compare(generation)
		Act.REDRAW:
			await _redraw(generation)
		Act.WIN:
			await _win(generation)


## 1粒ずつ落ちて、砕けて、もう一度立つ。
func _fall_to_the_end(generation: int) -> void:
	var view := _glasses[0]
	while view.unit.health > 0:
		_fall(view)
		if not await _wait(BEAT_SECONDS, generation):
			return
	_shatter(view)
	if await _wait(AGAIN_SECONDS, generation):
		view.show_unit(_unit_of(_page["glasses"][0]))
		view.motion.play_land(CardUnitFx.weight_for_cost(view.card.cost))


func _fall(view: CardView) -> void:
	view.unit.tick()
	view.motion.play_drop()


func _flip(view: CardView) -> void:
	view.stats.hold(view.unit)
	view.unit.flip()
	view.motion.play_flip()


func _strike(own: CardView, foe: CardView) -> void:
	var push := foe.motion.foot() - own.motion.foot()
	own.strike_impact.connect(_clash.bind(own, foe, push), CONNECT_ONE_SHOT)
	own.play_strike(foe.motion.foot())


func _clash(own: CardView, foe: CardView, push: Vector2) -> void:
	var given := own.unit.attack
	var taken := foe.unit.attack
	foe.unit.take_damage(given)
	own.unit.take_damage(taken)
	foe.motion.play_shatter(given, push)
	own.motion.play_shatter(taken, -push)
	if foe.unit.is_dead():
		_shatter(foe)


func _shatter(view: CardView) -> void:
	view.motion.play_break(view.card)
	view.show_unit(null)


## 札が砂になって流れ落ち、そこから器が立つ。
func _put_down(generation: int) -> void:
	var tile := _cards[0]
	var how := SandGrains.spray(
		CARD_POUR, CardUnitFx.sand_colors(tile.card), tile.size * 0.4, Vector2.ZERO
	)
	how.life = CARD_POUR_SECONDS
	var center := tile.global_position + tile.size * 0.5
	_tools.grains.stream(center, _plan.one, Vector2(16.0, 4.0), 0.0, CARD_POUR_SECONDS * 0.5, how)
	var tween := tile.create_tween()
	tween.tween_property(tile, "modulate:a", 0.0, CARD_POUR_SECONDS * 0.7)
	if not await _wait(CARD_POUR_SECONDS, generation):
		return
	var view := _glasses[0]
	view.visible = true
	view.feet.layer.visible = true
	view.motion.play_land(CardUnitFx.weight_for_cost(view.card.cost))


## 左は落ちて下へ残り、右は砕けて消える。
func _compare(generation: int) -> void:
	for i in FALLS:
		_fall(_glasses[0])
		if not await _wait(BEAT_SECONDS, generation):
			return
		_glasses[1].unit.take_damage(1)
		_glasses[1].motion.play_shatter(1, Vector2.RIGHT)
		if not await _wait(BEAT_SECONDS, generation):
			return


## 1体が日へ飛び込み、相手のHPを0にするまで続ける。手番が終わるたびに砂が1粒落ちて、攻撃力が増える。
func _win(generation: int) -> void:
	var view := _glasses[0]
	while true:
		view.strike_impact.connect(_hit_foe.bind(view), CONNECT_ONE_SHOT)
		view.play_strike(_foe_hp.target())
		if not await _wait(BLOW_SECONDS, generation) or _foe_hp.left == 0:
			return
		_fall(view)
		if not await _wait(REST_SECONDS, generation):
			return


## 見直しで沈んでいく途中の1体が当たっても、数え直したHPは減らさない。
func _hit_foe(view: CardView) -> void:
	if _glasses.has(view):
		_foe_hp.take(view.unit.attack)
		_foe_hp.spill(_tools.grains)


func _redraw(generation: int) -> void:
	var swapped: Dictionary = _page["redrawn"]
	for index: int in swapped:
		_homes[_cards[index]] += Vector2(0.0, _plan.under)
		_moves[_cards[index]] = _send_under(_cards[index], 0.0)
	if not await _wait(CARD_SECONDS + CARD_STAGGER, generation):
		return
	for index: int in swapped:
		_homes.erase(_cards[index])
		_moves.erase(_cards[index])
		_cards[index].queue_free()
		var tile := _tile(swapped[index], _place_of(index), _plan.card_unit)
		_cards.erase(tile)
		_cards[index] = tile
		_bring_up(tile, CARD_STAGGER * index)


# --- 添える字 --------------------------------------------------------------


func _paint_notes(shape: PaintedShape) -> void:
	if _page.get("act", Act.BOARD) != Act.READ:
		return
	# 上の砂と下の砂から線を引き、名前と数字を添える。
	var entry: Array = _page["glasses"][0]
	var tall := CardView.BOARD_ART_SIDE * _plan.one_scale
	var text := SandPalette.today().text
	var inks: Array[Color] = [SandPalette.health_ink, SandPalette.attack_ink]
	for i in 2:
		var at := _plan.one - Vector2(0.0, tall * READ_AT[i])
		var from := at + Vector2(tall * LEAD_FROM, 0.0)
		var to := at + Vector2(tall * _plan.lead_to, 0.0)
		ShapePaint.circle(shape.get_canvas_item(), from, DOT, text)
		shape.draw_line(from, to, text, LINE, true)
		var word_at := to + Vector2(_plan.note_px * 0.5, _plan.note_px * 0.36)
		SandText.line(shape, [HEALTH, ATTACK][i], word_at, _plan.note_px, text)
		var number_at := Vector2(word_at.x + _plan.note_px * 3.7, at.y + _plan.number_drop)
		SandText.line(shape, str(entry[i + 1]), number_at, _plan.number_px, inks[i])
