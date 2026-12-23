class_name ChallengePlank
extends Control
## 相手の中身と「挑む」の板(GameDesign.md 27章「画面」)。左に名前・特殊ルール・相手・強さ、
## 横は右端・縦は下に、砂色の「挑む」の面。

signal go_pressed
signal level_picked(level: SoloChallenge.Level)

const RECT := Rect2(0.0, 462.0, 1280.0, 144.0)
const PORTRAIT_RECT := Rect2(0.0, 806.0, 720.0, 330.0)
const LIP := 10.0
const GO_WIDTH := 330.0
const GO_HEIGHT := 110.0
## 「挑む」の面の左の辺の傾き(横)。
const GO_SLANT := 44.0
## 字の左端と、横で相手の列が始まる位置。
const LEFT := 52.0
const PORTRAIT_LEFT := 28.0
const FOE_LEFT := 560.0
const COLUMN_GAP := 24.0
const NAME_PX := Vector2i(38, 42)
const RULE_PX := Vector2i(17, 22)
const FOE_PX := Vector2i(18, 21)
const AIM_PX := Vector2i(14, 20)
const LEVEL_PX := Vector2i(19, 25)
const LEVEL_STEP := Vector2(104.0, 150.0)
const RULE_STEP := Vector2(25.0, 30.0)
const NAME_Y := Vector2(50.0, 52.0)
const RULE_Y := Vector2(84.0, 88.0)
const FOE_Y := 44.0
const AIM_Y := 69.0
const FOOT_Y := 116.0
## 縦の、相手の行と強さの行(板の上端から)。
const PORTRAIT_FOE_Y := 152.0
const PORTRAIT_FOOT_Y := 200.0

var _challenge: SoloChallenge
var _best := 0
var _rule := ""
var _portrait := false
## 強さの代わりに置く1行(今週の主)。
var _foot_note := ""
var _go := GoFace.new()
var _levels: Array[LevelWord] = []


## 砂色の「挑む」。押せないときは板に沈んだ色になり、理由を下に出す。
class GoFace:
	extends SandTap
	const TITLE := "挑む"
	const TITLE_PX := Vector2i(46, 50)
	const NOTE_PX := Vector2i(15, 20)
	const TRACKING := 8.0
	const TITLE_AT := Vector2(20.0, 6.0)
	const PORTRAIT_TITLE_AT := Vector2(0.0, 8.0)
	const NOTE_AT := Vector2(18.0, 40.0)
	const PORTRAIT_NOTE_INSET := 28.0
	const SINK := 3.0
	const LIGHTEN := 0.16
	const DARKEN := 0.10
	const OFF_ALPHA := 0.45
	const OFF_NOTE_ALPHA := 0.9

	var note := ""
	var portrait := false

	func _draw() -> void:
		var palette := SandPalette.today()
		var slant := 0.0 if portrait else GO_SLANT
		var corners := PackedVector2Array(
			[Vector2(slant, 0.0), Vector2(size.x, 0.0), size, Vector2(0.0, size.y)]
		)
		var high := palette.sand_hi.lightened(LIGHTEN * _hover * (1.0 - _press))
		var low := palette.sand_mid.lightened(LIGHTEN * _hover * (1.0 - _press))
		if disabled:
			high = palette.plate_top
			low = palette.plate_top.darkened(DARKEN)
		elif _press > 0.0:
			high = high.darkened(DARKEN * _press)
			low = low.darkened(DARKEN * _press)
		ShapePaint.polygon(get_canvas_item(), corners, PackedColorArray([high, high, low, low]))
		var ink := palette.text if disabled else palette.ink
		var sink := Vector2(0.0, SINK * _press)
		var center := size * 0.5 + sink
		var at := center + (PORTRAIT_TITLE_AT if portrait else TITLE_AT)
		var title_ink := Color(ink, OFF_ALPHA) if disabled else ink
		var middle := HORIZONTAL_ALIGNMENT_CENTER
		var px := TITLE_PX.y if portrait else TITLE_PX.x
		SandText.title(self, TITLE, at, px, title_ink, TRACKING, middle)
		var note_ink := Color(ink, OFF_NOTE_ALPHA) if disabled else ink
		if portrait:
			var right := Vector2(size.x - PORTRAIT_NOTE_INSET, center.y + TITLE_AT.y)
			SandText.line(self, note, right, NOTE_PX.y, note_ink, HORIZONTAL_ALIGNMENT_RIGHT)
		else:
			SandText.line(self, note, center + NOTE_AT, NOTE_PX.x, note_ink, middle)


## 強さ1つ。選んでいるものに下線、越えたものに灯った粒。
class LevelWord:
	extends SandTap
	## 押せる範囲の、字の足元から上と下(横 / 縦)。
	const ABOVE := Vector2(28.0, 54.0)
	const BELOW := Vector2(14.0, 19.0)
	const LIGHT := 0.2
	const LIGHT_GAP := 2.4
	const LIGHT_RISE := 0.36
	const LINE_DROP := 0.42
	const LINE := 3.0
	const DIM := 0.3

	var level := SoloChallenge.Level.BEGINNER
	var picked := false
	var crossed := false
	var px := 19
	var _foot := 0.0

	func arrange(at: Vector2, font_px: int, step: float, portrait: bool) -> void:
		px = font_px
		_foot = ABOVE.y if portrait else ABOVE.x
		size = Vector2(step, _foot + (BELOW.y if portrait else BELOW.x))
		position = at - Vector2(0.0, _foot)
		queue_redraw()

	func _draw() -> void:
		var palette := SandPalette.today()
		var at := Vector2(0.0, _foot)
		var color := palette.text if picked else palette.soft.lerp(palette.text, _hover)
		var width := SandText.line(self, SoloChallenge.LEVEL_NAMES[level], at, px, color)
		var radius := px * LIGHT
		var light := at + Vector2(width + radius * LIGHT_GAP, -px * LIGHT_RISE)
		var glow := palette.accent if crossed else Color(palette.soft, DIM)
		ShapePaint.circle(get_canvas_item(), light, radius, glow, true)
		var line := Rect2(at + Vector2(0.0, px * LINE_DROP), Vector2(width, LINE))
		if picked:
			draw_rect(line, palette.accent)
		elif _hover > 0.0:
			line.size.x *= _hover
			draw_rect(line, Color(palette.accent, DIM))


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_go)
	_go.pressed.connect(func() -> void: go_pressed.emit())
	for level: SoloChallenge.Level in SoloChallenge.LEVELS:
		var word := LevelWord.new()
		word.level = level
		word.pressed.connect(func() -> void: level_picked.emit(level))
		_levels.append(word)
		add_child(word)


func arrange(portrait: bool) -> void:
	_portrait = portrait
	var rect := PORTRAIT_RECT if portrait else RECT
	position = rect.position
	size = rect.size
	_go.portrait = portrait
	if portrait:
		_go.position = Vector2(0.0, size.y - GO_HEIGHT)
		_go.size = Vector2(size.x, GO_HEIGHT)
	else:
		_go.position = Vector2(size.x - GO_WIDTH, 0.0)
		_go.size = Vector2(GO_WIDTH, size.y)
	var foot := Vector2(PORTRAIT_LEFT, PORTRAIT_FOOT_Y) if portrait else Vector2(FOE_LEFT, FOOT_Y)
	var step := LEVEL_STEP.y if portrait else LEVEL_STEP.x
	for i in _levels.size():
		_levels[i].arrange(foot + Vector2(i * step, 0.0), _px(LEVEL_PX), step, portrait)
	queue_redraw()


## `rule` は特殊ルール(まだ現れていない主は、現れる条件)、`best` は越えた強さ。
## `foot_note` を渡すと、強さの代わりにその1行を出す。
func show_challenge(
	challenge: SoloChallenge, rule: String, best: int, go_note: String, foot_note := ""
) -> void:
	_challenge = challenge
	_rule = rule.trim_suffix("。")
	_best = best
	_foot_note = foot_note
	_go.note = go_note
	for word in _levels:
		word.visible = not challenge.gate.is_boss()
		word.picked = word.level == challenge.level
		word.crossed = best >= word.level
		word.queue_redraw()
	_go.queue_redraw()
	queue_redraw()


func lock(locked: bool) -> void:
	_go.disabled = locked
	_go.queue_redraw()


func _px(pair: Vector2i) -> int:
	return pair.y if _portrait else pair.x


func _draw() -> void:
	var palette := SandPalette.today()
	SandSlab.draw_plank(get_canvas_item(), Rect2(Vector2.ZERO, size), palette, LIP)
	if _challenge == null:
		return
	var left := PORTRAIT_LEFT if _portrait else LEFT
	var top := NAME_Y.y if _portrait else NAME_Y.x
	SandText.title(
		self, _challenge.gate.display_name, Vector2(left, top), _px(NAME_PX), palette.text, 2.0
	)
	var room := size.x - left * 2.0 if _portrait else FOE_LEFT - left - COLUMN_GAP
	var rows := SandText.paragraph(_rule, _px(RULE_PX), room)
	var at := Vector2(left, RULE_Y.y if _portrait else RULE_Y.x)
	for row in rows:
		SandText.line(self, row, at, _px(RULE_PX), palette.text)
		at.y += RULE_STEP.y if _portrait else RULE_STEP.x
	_draw_foe(palette)


func _draw_foe(palette: SandPalette) -> void:
	var foe := "相手  %s" % _challenge.foe_name()
	var aim := SoloChallenge.aim_of(_challenge.gate, _challenge.cpu_deck)
	if _portrait:
		var at := Vector2(PORTRAIT_LEFT, PORTRAIT_FOE_Y)
		SandText.line(self, foe, at, FOE_PX.y, palette.accent)
	else:
		SandText.line(self, foe, Vector2(FOE_LEFT, FOE_Y), FOE_PX.x, palette.accent)
		var room := size.x - GO_WIDTH - FOE_LEFT
		var left := HORIZONTAL_ALIGNMENT_LEFT
		SandText.line(self, aim, Vector2(FOE_LEFT, AIM_Y), AIM_PX.x, palette.soft, left, room)
	if not _foot_note.is_empty():
		var foot := Vector2(FOE_LEFT, FOOT_Y)
		if _portrait:
			foot = Vector2(PORTRAIT_LEFT, PORTRAIT_FOOT_Y)
		SandText.line(self, _foot_note, foot, _px(AIM_PX), palette.soft)
