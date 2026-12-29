class_name PuzzleRack
extends Control
## 砂に番号順に立つ問題の並びと入力(GameDesign.md 24章)。触れるとその問題が空で読め、押すかなぞると選ぶ。

## 触れている問題が替わった(離れたら null)。
signal touched(stage: PuzzleStageData)
## 押すかなぞって、別の問題を選んだ。
signal chosen(stage: PuzzleStageData)
## 1つの砂が落ちきった。
signal drained(stage: PuzzleStageData)

const DRAIN_SECONDS := 1.0
const DRAIN_GAP := 0.3
const DUST := 16
const DUST_AREA := Vector2(0.4, 0.05)
const DUST_SPEED := Vector2(0.0, -80.0)
const DUST_SPREAD := Vector2(80.0, 40.0)
const DUST_GRAVITY := 420.0
## 途中で選び直されたとき、残りを一度に進める秒数。
const SHOW_LIMIT := 60.0

var _plan := Plan.new()
var _glasses: Array[PuzzleGlass] = []
var _numbers := PaintedShape.new(_paint_numbers)
var _grains := SandGrains.new()
var _chosen: PuzzleGlass
var _hovered: PuzzleGlass
var _show: Tween


## 横と縦の座標の組。`first` は1つ目の足元、`step` は列と段の間。
class Plan:
	extends RefCounted
	var first := Vector2(100.0, 642.0)
	var step := Vector2(77.0, 0.0)
	var columns := 15
	## 1つおきに奥へ下げる量。
	var stagger := -46.0
	var tall := 92.0
	var number_drop := 30.0
	var number_px := 18


static func _portrait_plan() -> Plan:
	var plan := Plan.new()
	plan.first = Vector2(92.0, 880.0)
	plan.step = Vector2(134.0, 158.0)
	plan.columns = 5
	plan.stagger = 0.0
	plan.tall = 112.0
	plan.number_drop = 38.0
	plan.number_px = 25
	return plan


func _init() -> void:
	for stage in PuzzleLibrary.all_stages():
		_glasses.append(PuzzleGlass.new(stage))
	_numbers.show_behind_parent = true
	add_child(_numbers)
	# 奥へ下げた列を先に置く(手前の器が重なるように)。
	for row: int in [1, 0]:
		for i in range(row, _glasses.size(), 2):
			add_child(_glasses[i])
	add_child(_grains)
	mouse_exited.connect(_hover_on.bind(null))


func compose(portrait: bool, ground: SandGround) -> void:
	_plan = _portrait_plan() if portrait else Plan.new()
	for i in _glasses.size():
		_glasses[i].stand(foot_of(i), _plan.tall, ground)
	var rows := ceili(_glasses.size() / float(_plan.columns))
	var top := _plan.first.y + minf(_plan.stagger, 0.0) - _plan.tall * PuzzleGlass.BIG
	position = Vector2(_plan.first.x - _plan.step.x * 0.5, top)
	size = Vector2(
		_plan.step.x * _plan.columns,
		_plan.first.y + _plan.step.y * (rows - 1) + _plan.number_drop + _plan.number_px - top
	)
	for part: CanvasItem in _glasses + [_grains, _numbers]:
		part.position = (part.position if part is PuzzleGlass else Vector2.ZERO) - position
	_numbers.repaint()


## i番目の足元(画面の上)。
func foot_of(i: int) -> Vector2:
	var column := i % _plan.columns
	var at := _plan.first + _plan.step * Vector2(column, floori(i / float(_plan.columns)))
	at.y += _plan.stagger * (column % 2)
	return at


func show_solved(solved: Dictionary) -> void:
	_finish()
	for glass in _glasses:
		glass.show_solved(solved.has(glass.stage.id))
	_numbers.repaint()


func choose(stage: PuzzleStageData, moving := true) -> void:
	for glass in _glasses:
		if glass.stage == stage:
			if glass == _chosen:
				return
			if _chosen != null:
				_chosen.choose(false, moving)
			_chosen = glass
			glass.choose(true, moving)
	_numbers.repaint()


## 解いて戻ったとき: 解いた問題の砂が、番号順に落ちきる。`then` は全部が落ちたあと。
func celebrate(solved: Dictionary, then: Callable) -> void:
	_finish()
	var fresh := _glasses.filter(
		func(glass: PuzzleGlass) -> bool: return solved.has(glass.stage.id) and not glass.solved
	)
	if fresh.is_empty():
		return
	_show = create_tween()
	for glass: PuzzleGlass in fresh:
		_show.tween_callback(SoundBank.play.bind(SoundBank.Sfx.FLIP))
		_show.tween_method(glass.drain, 0.0, 1.0, DRAIN_SECONDS)
		_show.tween_callback(_land.bind(glass))
		_show.tween_interval(DRAIN_GAP)
	_show.tween_callback(then)


func _land(glass: PuzzleGlass) -> void:
	glass.show_solved(true)
	_numbers.repaint()
	SoundBank.play(SoundBank.Sfx.PLACE)
	var palette := SandPalette.today()
	var how := SandGrains.spray(
		DUST, [palette.sand_hi, palette.sand_mid], DUST_AREA * _plan.tall, DUST_SPEED
	)
	how.spread = DUST_SPREAD
	how.gravity = DUST_GRAVITY
	how.floor_y = glass.position.y + position.y
	_grains.burst(glass.position + position, how)
	drained.emit(glass.stage)


func _finish() -> void:
	if _show != null and _show.is_valid():
		_show.custom_step(SHOW_LIMIT)
		_show.kill()
	_show = null


func _gui_input(event: InputEvent) -> void:
	var motion := event as InputEventMouseMotion
	if motion != null:
		var under := _glass_at(motion.position)
		_hover_on(under)
		if motion.button_mask & MOUSE_BUTTON_MASK_LEFT:
			_pick(under)
		return
	var button := event as InputEventMouseButton
	if button != null and button.pressed and button.button_index == MOUSE_BUTTON_LEFT:
		_pick(_glass_at(button.position))


func _pick(glass: PuzzleGlass) -> void:
	if glass == null or glass == _chosen:
		return
	_finish()
	SoundBank.play(SoundBank.Sfx.HOVER)
	choose(glass.stage)
	chosen.emit(glass.stage)


func _hover_on(glass: PuzzleGlass) -> void:
	if glass == _hovered:
		return
	if _hovered != null:
		_hovered.hover(false)
	_hovered = glass
	if glass != null:
		glass.hover(true)
	touched.emit(glass.stage if glass != null else null)


func _glass_at(at: Vector2) -> PuzzleGlass:
	if not Rect2(Vector2.ZERO, size).has_point(at):
		return null
	var column := mini(floori(at.x / _plan.step.x), _plan.columns - 1)
	var row := 0
	if _plan.step.y > 0.0:
		var low := _plan.first.y - position.y + _plan.number_drop + _plan.number_px
		row = maxi(ceili((at.y - low) / _plan.step.y), 0)
	var i := row * _plan.columns + column
	return _glasses[i] if i < _glasses.size() else null


func _paint_numbers(shape: PaintedShape) -> void:
	var palette := SandPalette.today()
	for i in _glasses.size():
		var ink := palette.ink if _glasses[i] == _chosen else palette.ink_soft
		var at := foot_of(i) + Vector2(0.0, _plan.number_drop)
		SandText.line(shape, str(i + 1), at, _plan.number_px, ink, HORIZONTAL_ALIGNMENT_CENTER)
