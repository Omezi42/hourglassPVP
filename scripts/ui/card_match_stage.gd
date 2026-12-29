class_name CardMatchStage
extends RefCounted
## 対局画面の砂丘と、演出の道具(Architecture.md 10.24節)。
##
## 奥が相手・手前が自分の砂丘。境に手番の板(`MatchRail`)を挟み、手番の側を明るくする。
## 演出が使う砂粒・跡・砂の面の組(`SandStage`)もここが作り、駒と進行役へ配る。

const PUFF_RADIUS := 74.0
const PUFF_SECONDS := 0.35
const PUFF_GRAINS := 12
const PUFF_AREA := Vector2(50.0, 4.0)
const PUFF_THROW := Vector2(0.0, -50.0)
const PUFF_SPREAD := Vector2(150.0, 60.0)
const TURN_SECONDS := 0.5
## 自分の番と相手の番で、それぞれの砂丘へ掛ける色。
const OWN_REST := Color(0.74, 0.70, 0.80)
const FOE_LIT := Color(1.28, 1.22, 1.14)
## 相手の砂丘に敷く布は、砂と同じだけ暗く冷やす。
const FOE_CLOTH := Color(0.60, 0.40, 0.50)
const FOE_FRONT := 0
const OWN_FRONT := 1
## 砂丘を流す(`flow()`)とき、布とくぼみが動く幅。手前の砂(`front.gdshader` の `DRIFT`)とそろえる。
const FLOW_REACH := 380.0

var scene := SandScene.new()
var rail := MatchRail.new()
var tools := SandStage.new()
## くぼみ・足元の輪・影の層(`CardViewFeet.lay_floor()`)。
var floor_layer := Control.new()

var _screen: Control
var _palette: SandPalette
var _pose: SandPose
## 0=自分の番、1=相手の番。
var _away := 0.0
var _own_turn := true
var _tween: Tween
var _flow: Tween
## 両者の砂丘に敷くプレイマット(GameDesign.md 9章)。
var _own_mat := SandMat.new()
var _foe_mat := SandMat.new()


func _init(screen: Control) -> void:
	_screen = screen
	_foe_mat.shade = FOE_CLOTH
	tools.grains = SandGrains.new()
	tools.traces = SandTraces.new()
	floor_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	screen.add_child(scene)
	screen.add_child(_own_mat)
	screen.add_child(floor_layer)
	screen.add_child(tools.traces)
	tools.grave = _grave_position


## 今日の砂の色が替わっていて、置き直しが要るか。
func stale() -> bool:
	return _palette != SandPalette.today()


func place(layout: CardMatchLayout) -> void:
	_palette = SandPalette.today()
	_pose = load(layout.pose_path)
	scene.show_pose(_pose, _palette, layout.screen_size)
	scene.slip_behind_front(_foe_mat, OWN_FRONT)
	if rail.get_parent() == null:
		scene.add_child(rail)
		scene.move_child(rail, scene.front_layer(OWN_FRONT).get_index())
	rail.place(layout)
	tools.traces.size = layout.screen_size
	tools.foe = _ground(FOE_FRONT, layout)
	tools.own = _ground(OWN_FRONT, layout)
	_own_mat.lay(tools.own, layout.own_mat)
	_foe_mat.lay(tools.foe, layout.foe_mat)
	_set_away(_away)


## 両者のマットを敷き替える。
func lay_mats(own_id: String, foe_id: String) -> void:
	_own_mat.mat_id = own_id if PlaymatLibrary.has(own_id) else PlaymatLibrary.DEFAULT_ID
	_foe_mat.mat_id = foe_id if PlaymatLibrary.has(foe_id) else PlaymatLibrary.DEFAULT_ID


## 飛んでいる砂粒と、砂の跡を消す(どちらも前の向きの座標に残るため)。
func sweep() -> void:
	tools.grains.clear()
	tools.traces.clear()


## 揺れの対象にする砂の面。
func shaken() -> Array[Control]:
	var fronts: Array[Control] = [scene.front_layer(FOE_FRONT), scene.front_layer(OWN_FRONT)]
	return fronts + ([_own_mat, _foe_mat, floor_layer] as Array[Control])


## 手番の側を明るくする。`at_once` なら動かさない。
func show_turn(own: bool, at_once: bool) -> void:
	if own == _own_turn and not at_once:
		return
	_own_turn = own
	if _tween != null and _tween.is_valid():
		_tween.kill()
	var goal := 0.0 if own else 1.0
	if at_once:
		_set_away(goal)
		return
	_tween = _screen.create_tween()
	_tween.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_tween.tween_method(_set_away, _away, goal, TURN_SECONDS)


## 同じ姿のまま、砂丘を左へ流す(誘導対局の盤面の移り変わり。Architecture.md 10.24節)。
## 布とくぼみは地形の絵とは別の節なので、同じ幅と緩急で動かす。`half` は前の物が薄れきった半ばで、`done` は着いたところで呼ぶ。
func flow(seconds: float, half: Callable, done: Callable) -> void:
	stop_flow()
	scene.travel(_pose, _palette, scene.size, 1, seconds)
	_flow = _screen.create_tween().set_trans(Tween.TRANS_CUBIC)
	_flow.tween_method(_carry, 0.0, 0.5, seconds * 0.5).set_ease(Tween.EASE_IN)
	_flow.tween_callback(half)
	_flow.tween_method(_carry, 0.5, 1.0, seconds * 0.5).set_ease(Tween.EASE_OUT)
	_flow.tween_callback(done)


func stop_flow() -> void:
	if _flow != null and _flow.is_valid():
		_flow.kill()
	_carry(1.0)


## `gone` は流れた割合。前の物は左へ出て行きながら薄れ、半ばからは次の物が右から入ってくる。
func _carry(gone: float) -> void:
	var shift := -gone if gone < 0.5 else 1.0 - gone
	for part: CanvasItem in [_own_mat, _foe_mat, floor_layer, tools.traces, tools.grains]:
		part.position.x = shift * FLOW_REACH
		part.modulate.a = absf(1.0 - gone * 2.0)


## 砂に触れた返事: 波紋が1つ広がり、砂が小さく舞う。
func puff(at: Vector2) -> void:
	var ground := tools.ground_at(at.y)
	tools.traces.ripple(ground, at, PUFF_RADIUS, PUFF_SECONDS)
	var how := SandGrains.spray(PUFF_GRAINS, ground.dust, PUFF_AREA, PUFF_THROW)
	how.spread = PUFF_SPREAD
	how.life = PUFF_SECONDS
	how.gravity = 700.0
	how.floor_y = at.y + 5.0
	tools.grains.burst(at, how)


func _ground(front: int, layout: CardMatchLayout) -> SandGround:
	return SandGround.of(_pose.fronts[front], _palette, layout.screen_size.y, _pose.pattern_scale)


func _set_away(value: float) -> void:
	_away = value
	var foe_tint := Color.WHITE.lerp(FOE_LIT, value)
	var own_tint := Color.WHITE.lerp(OWN_REST, value)
	scene.light(FOE_FRONT, foe_tint)
	scene.light(OWN_FRONT, own_tint)
	tools.foe.tint = foe_tint
	tools.own.tint = own_tint
	_foe_mat.tone(foe_tint)
	_own_mat.tone(own_tint)
	for view: CardView in _screen._foe_slots:
		view.feet.tone(foe_tint)
	for view: CardView in _screen._own_slots:
		view.feet.tone(own_tint)


func _grave_position(foe_side: bool) -> Vector2:
	var band: MatchInfoBand = _screen._foe_bar if foe_side else _screen._own_bar
	return band.get_global_transform() * band.graveyard_rect().get_center()
