class_name GateField
extends Control
## 稜線に立つ15の器の並びと入力(GameDesign.md 27章「関門の画面」)。押す・なぞる・乗る を1つの面で受ける。
## 選んだものだけ幅を広く取って大きく立たせ、日をその後ろへ動かす。

## 押すかなぞって、別の器を選んだ。
signal chosen(gate: SoloGateData)

const POSE := "gates"
const AREA := Rect2(0.0, 100.0, 1280.0, 352.0)
const PORTRAIT_AREA := Rect2(0.0, 130.0, 720.0, 664.0)
## 縦の3段の境目(奥 / 中 / 手前)。
const PORTRAIT_SPLITS := Vector2(396.0, 588.0)
const GATES_IN_FRONT := 5
const SLIDE_SECONDS := 0.28
## 選んだものの幅(高さに対する比)。
const WIDE := 1.08
## まだ現れていない主を選んだときの大きさ(選んだときの高さに対する比)。
const HIDDEN_TALL := 0.8
const RISE_SECONDS := 0.55
const LIGHT_SECONDS := 0.16
const EMERGE_SECONDS := 0.5
## 途中で選び直されたとき、残りを一度に進める秒数。
const SHOW_LIMIT := 60.0
const DUST := 26
const DUST_AREA := Vector2(0.5, 6.0)
const DUST_SPEED := Vector2(0.0, -90.0)
const DUST_SPREAD := Vector2(90.0, 60.0)
const SPARKS := 12
const SPARK_SPREAD := Vector2(60.0, 60.0)
const DUST_GRAVITY := 420.0


## 1列ぶんの置き方。
class Band:
	extends RefCounted
	var stands: Array[GateStand] = []
	## 立つ砂の面(奥から)。
	var front := 0
	var left := 0.0
	var right := 0.0
	var tall := 0.0
	var big := 0.0
	## 押せる高さの範囲。
	var reach := Vector2.ZERO


var _stands: Array[GateStand] = []
var _bands: Array[Band] = []
var _chosen: GateStand
var _hovered: GateStand
var _view: SandView
var _portrait := false
var _slide: Tween
var _show: Tween
var _grains := SandGrains.new()


func _init(view: SandView) -> void:
	_view = view
	var gates := SoloGateLibrary.all_gates() + SoloGateLibrary.all_bosses()
	for i in gates.size():
		var stand := GateStand.new(gates[i], i)
		stand.surfaced.connect(_on_surfaced.bind(stand))
		_stands.append(stand)
	add_child(_grains)
	mouse_exited.connect(_hover_on.bind(null))


## 表示する段階。`lit` は関門・主のidから灯す粒の数、`crossed` は越えた関門の数。
func show_progress(lit: Dictionary, crossed: int) -> void:
	for stand in _stands:
		stand.show_state(int(lit.get(stand.gate.id, 0)), crossed >= stand.gate.opens_at)


## 縦横が変わった・色が替わったときに、列ごと置き直す。
func arrange(portrait: bool) -> void:
	_portrait = portrait
	var area := PORTRAIT_AREA if portrait else AREA
	position = area.position
	size = area.size
	_grains.position = -position
	_bands = _portrait_bands() if portrait else _landscape_bands()
	for band in _bands:
		var behind := _view.middle if band.front == 0 else _view.ledge(band.front - 1)
		for stand in band.stands:
			stand.settle_in(behind, _view.ledge(band.front), portrait)
	if _chosen != null:
		choose(_chosen.gate, false)


func _landscape_bands() -> Array[Band]:
	var count := SoloGateLibrary.all_gates().size()
	var gates := _band(_stands.slice(0, count), 0, Vector2(20.0, 880.0), Vector2(100.0, 250.0))
	var lords := _band(_stands.slice(count), 0, Vector2(892.0, 1262.0), Vector2(132.0, 250.0))
	gates.reach = Vector2(AREA.position.y, AREA.end.y)
	lords.reach = gates.reach
	return [gates, lords]


## 手前に関門5・中に関門6・奥に主4。
func _portrait_bands() -> Array[Band]:
	var count := SoloGateLibrary.all_gates().size()
	var edge := Vector2(20.0, 700.0)
	var lords := _band(_stands.slice(count), 0, Vector2(90.0, 660.0), Vector2(118.0, 186.0))
	var middle := _band(_stands.slice(GATES_IN_FRONT, count), 1, edge, Vector2(96.0, 186.0))
	var near := _band(_stands.slice(0, GATES_IN_FRONT), 2, edge, Vector2(104.0, 186.0))
	lords.reach = Vector2(PORTRAIT_AREA.position.y, PORTRAIT_SPLITS.x)
	middle.reach = PORTRAIT_SPLITS
	near.reach = Vector2(PORTRAIT_SPLITS.y, PORTRAIT_AREA.end.y)
	return [lords, middle, near]


func _band(stands: Array[GateStand], front: int, span: Vector2, talls: Vector2) -> Band:
	var band := Band.new()
	band.stands = stands
	band.front = front
	band.left = span.x
	band.right = span.y
	band.tall = talls.x
	band.big = talls.y
	return band


## `gate` を選ぶ。`moving` のときは、並びと日が動いて移る。
func choose(gate: SoloGateData, moving := true) -> void:
	_chosen = _stand_of(gate)
	if _slide != null and _slide.is_valid():
		_slide.kill()
	var from := {}
	var goal := {}
	for band in _bands:
		_measure(band, goal)
	for stand in _stands:
		from[stand] = Vector3(stand.position.x, stand.tall, stand.up)
	var disc := SandLand.disc_of(POSE)
	var disc_to := Vector2(goal[_chosen].x, disc.y)
	_chosen.sharpen(goal[_chosen].y)
	if not moving:
		_step(1.0, from, goal, disc, disc_to)
		_chosen.bring_forward()
		return
	_slide = create_tween()
	_slide.set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	_slide.tween_method(_step.bind(from, goal, disc, disc_to), 0.0, 1.0, SLIDE_SECONDS)


func _step(
	gone: float, from: Dictionary, goal: Dictionary, disc: Vector2, disc_to: Vector2
) -> void:
	for band in _bands:
		var ridge := SandLand.front_of(POSE, band.front)
		for stand in band.stands:
			var now: Vector3 = (from[stand] as Vector3).lerp(goal[stand], gone)
			stand.place(Vector2(now.x, ridge.crest_at(now.x)), now.y, now.z)
	_chosen.bring_forward()
	SandLand.move_disc(POSE, disc.lerp(disc_to, gone))


## 1列の行き先(x・高さ・立ち具合)。
func _measure(band: Band, goal: Dictionary) -> void:
	var x := band.left
	for stand in band.stands:
		var mine := stand == _chosen
		var span := _span(band, stand)
		var tall := band.big if mine else band.tall
		var up := 1.0 if mine else stand.rest_up()
		if mine and not stand.appeared:
			tall *= HIDDEN_TALL
			up = 0.0
		goal[stand] = Vector3(x + span * 0.5, tall, up)
		x += span


## `stand` に割り当てる幅。選んだものだけ、大きさに合わせて広い。
func _span(band: Band, stand: GateStand) -> float:
	var wide := band.big / band.tall * WIDE
	var extra := wide - 1.0 if band.stands.has(_chosen) else 0.0
	var one := (band.right - band.left) / (band.stands.size() + extra)
	return one * wide if stand == _chosen else one


func _stand_of(gate: SoloGateData) -> GateStand:
	for stand in _stands:
		if stand.gate.id == gate.id:
			return stand
	return _stands[0]


func _gui_input(event: InputEvent) -> void:
	var motion := event as InputEventMouseMotion
	if motion != null:
		var under := _stand_at(motion.position + position)
		_hover_on(under)
		if motion.button_mask & MOUSE_BUTTON_MASK_LEFT:
			_pick(under)
		return
	var button := event as InputEventMouseButton
	if button != null and button.pressed and button.button_index == MOUSE_BUTTON_LEFT:
		_pick(_stand_at(button.position + position))


func _pick(stand: GateStand) -> void:
	if stand == null or stand == _chosen:
		return
	_finish_show()
	SoundBank.play(SoundBank.Sfx.HOVER)
	choose(stand.gate)
	chosen.emit(stand.gate)


func _hover_on(stand: GateStand) -> void:
	if stand == _hovered:
		return
	if _hovered != null:
		_hovered.hover(false)
	_hovered = stand
	if _hovered != null:
		_hovered.hover(true)


## 画面の上の点 `at` にある器。割り当てた幅で分ける。
func _stand_at(at: Vector2) -> GateStand:
	for band in _bands:
		if at.x < band.left or at.y < band.reach.x or at.y > band.reach.y:
			continue
		var edge := band.left
		for stand in band.stands:
			edge += _span(band, stand)
			if at.x <= edge:
				return stand
	return null


## 越えて戻ったとき: 器が砂から立ち上がり、粒が1つずつ灯り、続けて新しい主の頭が出る。
func celebrate(lit: Dictionary, crossed: int) -> void:
	_finish_show()
	var waiting := func(stand: GateStand) -> bool:
		var grown := int(lit.get(stand.gate.id, 0)) > stand.lit
		return grown or (not stand.appeared and crossed >= stand.gate.opens_at)
	if not _stands.any(waiting):
		return
	_show = create_tween()
	for stand in _stands:
		var next := int(lit.get(stand.gate.id, 0))
		if next <= stand.lit:
			continue
		if stand.lit == 0:
			_show.tween_method(_lift.bind(stand), 0.0, 1.0, RISE_SECONDS).set_trans(
				Tween.TRANS_CUBIC
			)
		for i in range(stand.lit, next):
			_show.tween_callback(_light.bind(stand, i + 1))
			_show.tween_interval(LIGHT_SECONDS)
	for stand in _stands:
		if not stand.appeared and crossed >= stand.gate.opens_at:
			_show.tween_callback(_appear.bind(stand))
			_show.tween_method(_push_out.bind(stand), 1.0, 0.0, EMERGE_SECONDS).set_ease(
				Tween.EASE_OUT
			)


## `celebrate()` の動きが終わるまで待つ。
func settled() -> void:
	if _show != null and _show.is_running():
		await _show.finished


## まだ越えていない姿へ戻しておく(これから立ち上がるため)。
func sink(gate: SoloGateData) -> void:
	_lift(0.0, _stand_of(gate))


func _finish_show() -> void:
	if _show != null and _show.is_valid():
		_show.custom_step(SHOW_LIMIT)
		_show.kill()
	_show = null


func _lift(up: float, stand: GateStand) -> void:
	stand.place(stand.position, stand.tall, up)


func _light(stand: GateStand, count: int) -> void:
	stand.show_state(count, true)
	SoundBank.play(SoundBank.Sfx.PLACE)
	var at := stand.light_at(count - 1)
	var how := SandGrains.spray(
		SPARKS, [SandPalette.today().accent], Vector2.ZERO, DUST_SPEED * 0.5
	)
	how.spread = SPARK_SPREAD
	how.gravity = DUST_GRAVITY
	_grains.burst(at, how)


## 主が現れる。頭だけの影から、埋もれた姿まで砂を押し上げて出る。
func _appear(stand: GateStand) -> void:
	stand.show_state(stand.lit, true)
	_on_surfaced(stand)


func _push_out(rest: float, stand: GateStand) -> void:
	var ridge := SandLand.front_of(POSE, _bands[_band_of(stand)].front)
	var spot := Vector2(stand.position.x, ridge.crest_at(stand.position.x))
	spot.y += stand.tall * (GateStand.HIDDEN - GateStand.SUNK) * rest
	stand.place(spot, stand.tall, 0.0)


## 砂が足元から散る。
func _on_surfaced(stand: GateStand) -> void:
	if not is_visible_in_tree() or not (_moving(_slide) or _moving(_show)):
		return
	var ground := SandLand.front_of(POSE, _bands[_band_of(stand)].front)
	var colors := ground.colors(SandPalette.today())
	var how := SandGrains.spray(
		DUST, [colors[0], colors[1]], Vector2(stand.tall * DUST_AREA.x, DUST_AREA.y), DUST_SPEED
	)
	how.spread = DUST_SPREAD
	how.gravity = DUST_GRAVITY
	how.floor_y = stand.position.y + stand.tall * GateStand.FOOT
	_grains.burst(stand.position, how)


func _band_of(stand: GateStand) -> int:
	for i in _bands.size():
		if _bands[i].stands.has(stand):
			return i
	return 0


static func _moving(tween: Tween) -> bool:
	return tween != null and tween.is_valid() and tween.is_running()
