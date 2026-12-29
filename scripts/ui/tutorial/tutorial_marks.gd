class_name TutorialMarks
extends Control
## 誘導対局の印(GameDesign.md 18章)。押す所は水色の線が脈打ち、指の通り道を砂粒が流れる。
## 話題の数字と駒は砂色の線で囲む。**手は塞がず、視線だけを誘導する。**
##
## 線は場所の大きさが変わったときだけ描き、脈は拡大と濃さだけで動かす(Architecture.md 10.10.3節)。

const WIDTH := 3.5
const FACE_CORNER := 8.0
const FACE_GROW := 5.0
const FOOT_GROW := 1.16
const NUMBER_GROW := 5.0
## 横に長い数字は、上下の行へ掛からないよう左右へだけ広げる。
const LINE_GROW := 8.0
const SEGMENTS := 48
## 外へ広がって消える波の、広がり(画素)と1回の秒数。
const WAVE := 13.0
const WAVE_SECONDS := 1.25
const BREATH := Vector2(0.72, 1.0)
## 数字の線は砂の上でも空の上でも読めるように、暗い線の上へ明るい線を重ねる。
const NUMBER_BACK := 2.4
const FADE_SPEED := 8.0

## 砂粒。手が替わってから流れ始めるまでと、次に流すまで。
const FIRST_FLOW := 0.45
const FLOW_EVERY := 2.3
const FLOW_GRAINS := 46
const FLOW_AREA := Vector2(7.0, 7.0)
const FLOW_SECONDS := 0.85
const FLOW_LAG := 0.55
const FLOW_LIFT := 26.0
const FLOW_SIZE := 5.0
const FLOW_LIGHT := 0.45

## 対局画面の砂粒の層。
var grains: SandGrains
## 足元の輪を置く層。駒より下へ敷き、輪が体力と攻撃力の数字を横切らないようにする。
var ground := Node2D.new()
var _time := 0.0
var _next_flow := FIRST_FLOW
var _way := PackedVector2Array()
var _marks: Array[Mark] = []


## 1か所ぶんの線と波。
class Mark:
	extends Node2D
	var spot: TutorialFocus.Spot
	## 押す所ではなく、いま話題にしている所か。
	var topic := false
	var _line := PaintedShape.new(_paint)
	var _wave := PaintedShape.new(_paint)
	var _painted := Vector2.ZERO
	var _painted_kind := -1

	func _init() -> void:
		add_child(_wave)
		add_child(_line)

	func aim(to: TutorialFocus.Spot, as_topic: bool) -> void:
		var same := topic == as_topic and _painted_kind == to.kind
		spot = to
		topic = as_topic
		position = to.center
		rotation = to.turn
		if same and _painted.is_equal_approx(to.size):
			return
		_painted = to.size
		_painted_kind = to.kind
		_line.repaint()
		_wave.repaint()

	func beat(time: float) -> void:
		var k := fposmod(time, WAVE_SECONDS) / WAVE_SECONDS
		var out := 1.0 - pow(1.0 - k, 2.0)
		_wave.visible = not topic
		_wave.scale = (_painted + Vector2.ONE * WAVE * 2.0 * out) / _painted.max(Vector2.ONE)
		_wave.modulate.a = 0.75 * (1.0 - k)
		var breath := (cos(time * TAU / WAVE_SECONDS) + 1.0) * 0.5
		_line.modulate.a = lerpf(BREATH.x, BREATH.y, breath)

	func _paint(shape: PaintedShape) -> void:
		var ci := shape.get_canvas_item()
		if spot.kind == TutorialFocus.Spot.Kind.FOOT:
			var radius := spot.size * 0.5 * FOOT_GROW
			var tone := SandPalette.today().sand_hi if topic else SandPalette.select
			UiPaint.draw_ellipse_ring(ci, Vector2.ZERO, radius, tone, WIDTH, SEGMENTS)
			return
		if not topic:
			UiKit.stroke(ci, _outline(), SandPalette.select, WIDTH)
			return
		UiKit.stroke(ci, _outline(), SandPalette.today().ink, WIDTH * NUMBER_BACK)
		UiKit.stroke(ci, _outline(), SandPalette.today().sand_hi, WIDTH)

	func _outline() -> PackedVector2Array:
		var face := Rect2(-spot.size * 0.5, spot.size)
		match spot.kind:
			TutorialFocus.Spot.Kind.TURN_END:
				var inner := face.grow(-WIDTH)
				return PackedVector2Array(
					[
						inner.position + Vector2(MatchTurnEnd.SLANT, 0.0),
						Vector2(inner.end.x, inner.position.y),
						inner.end,
						Vector2(inner.position.x, inner.end.y),
					]
				)
			TutorialFocus.Spot.Kind.ROUND:
				return UiKit.ellipse(
					Vector2.ZERO, spot.size * 0.5 + Vector2.ONE * NUMBER_GROW, SEGMENTS
				)
			TutorialFocus.Spot.Kind.LINE:
				return UiKit.rr(face.grow_individual(LINE_GROW, 0.0, LINE_GROW, 0.0), FACE_CORNER)
		return UiKit.rr(face.grow(FACE_GROW), FACE_CORNER)


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visibility_changed.connect(func() -> void: ground.visible = is_visible_in_tree())


## 台本の手が替わった。波と砂粒を出し直す。
func restart() -> void:
	_time = 0.0
	_next_flow = FIRST_FLOW
	_fade(0.0)


func _fade(alpha: float) -> void:
	modulate.a = alpha
	ground.modulate.a = alpha


## 毎コマ、いま示す場所を渡す(手札が並び替わるなど、場所は動くため)。
func show_spots(
	actions: Array[TutorialFocus.Spot], topics: Array[TutorialFocus.Spot], way: PackedVector2Array
) -> void:
	_way = way
	var count := actions.size() + topics.size()
	while _marks.size() < count:
		var mark := Mark.new()
		_marks.append(mark)
		add_child(mark)
	for i in _marks.size():
		_marks[i].visible = i < count
		if i >= count:
			continue
		var is_topic := i >= actions.size()
		var spot := topics[i - actions.size()] if is_topic else actions[i]
		var home: Node = ground if spot.kind == TutorialFocus.Spot.Kind.FOOT else self
		if _marks[i].get_parent() != home:
			_marks[i].reparent(home, false)
		_marks[i].aim(spot, is_topic)


func _process(delta: float) -> void:
	_time += delta
	_fade(minf(modulate.a + delta * FADE_SPEED, 1.0))
	for mark in _marks:
		if mark.visible:
			mark.beat(_time)
	if _time < _next_flow:
		return
	_next_flow = _time + FLOW_EVERY
	if _way.size() == 2 and grains != null:
		_flow()


func _flow() -> void:
	var select := SandPalette.select
	var colors := [select, select.lightened(FLOW_LIGHT), SandPalette.today().text]
	var how := SandGrains.spray(FLOW_GRAINS, colors, FLOW_AREA, Vector2.ZERO)
	how.life = FLOW_SECONDS
	how.size = FLOW_SIZE
	grains.stream(_way[0], _way[1], FLOW_AREA, FLOW_LIFT, FLOW_LAG, how)
