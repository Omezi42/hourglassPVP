class_name TutorialVoice
extends Control
## すなえると、その言葉(GameDesign.md 18章)。枠は持たず、空いている砂と空へ字を直に書く。
## 何を言うかは `CardMatchTutorial` が渡す。
##
## 誘導対局で相手の駒が立つのは左から2つめのくぼみだけなので、対局中は相手の砂丘の右側を使う。盤面は隠れない。

## 「つぎへ」を押した。
signal next_pressed

## いる場所。対局中 / 結果の画面。
enum Place { BOARD, RESULT }
## 字の色。地の色 / いま覚えてほしい語 / 体力 / 攻撃力。
enum Ink { PLAIN, KEY, HEALTH, ATTACK }

const NEXT := "つぎへ"
const DOT_STEP := 0.95
const DOT_RADIUS := 0.24
const DOT_LEFT_ALPHA := 0.32
## 1字ずつ現れる速さと、黙るときに薄れる秒数。
const CHAR_SECONDS := 0.016
const FADE_SECONDS := 0.2
const MIN_PX := 15
## 砂の目の上でも読めるように、字の後ろへ敷く影。
const SHADE := 5
const SHADE_ALPHA := 0.55
## いま覚えてほしい語を囲む印。画面には出さない。
const KEY_OPEN := "["
const KEY_CLOSE := "]"
## 数字の丸と同じ色で書く語。
const STAT_WORDS := {"体力": Ink.HEALTH, "攻撃力": Ink.ATTACK}

var figure := Sunaeru.new()
## いま言っている文(印を外したもの)。
var text := ""

var _plan: Plan
var _portrait := false
var _place := Place.BOARD
var _rows := PackedStringArray()
## 1字ごとの色(改行は数えない)。
var _inks: Array[Ink] = []
var _px := 20
var _shown := 0
var _letters := Control.new()
var _next := SandSlab.make(NEXT, Vector2.ZERO, UiPalette.T_BODY, SandSlab.Kind.BRIGHT)
var _dots := PaintedShape.new(_paint_dots)
## いまの盤面・勝った数・盤面の数。
var _stage := 0
var _won := 0
var _boards := 0
var _tween: Tween
var _fade: Tween


## 置き方。字の位置は画面の上の座標。
class Plan:
	extends RefCounted
	## すなえるの足元と、器の高さ。
	var foot := Vector2.ZERO
	var tall := 96.0
	## 字の左端・縦の中心・幅・収める高さ・大きさ・行送り(字の大きさに対する比)。
	var left := 0.0
	var middle := 0.0
	var room := 0.0
	var height := 0.0
	var px := 20
	var pitch := 1.5
	var next := Rect2()
	var next_px := 20
	## 進み具合の点の、左端の点。使わない場所では INF。
	var dots := Vector2.INF


static func plan_for(place: Place, portrait: bool) -> Plan:
	var plan := Plan.new()
	match place:
		Place.BOARD:
			_plan_board(plan, portrait)
		Place.RESULT:
			_plan_result(plan, portrait)
	return plan


## 字は、相手の布(プレイマット)の縁より内側へ収める。縁の模様が字に掛かると読みにくいため。
static func _plan_board(plan: Plan, portrait: bool) -> void:
	if portrait:
		plan.foot = Vector2(318, 490)
		plan.tall = 100.0
		plan.left = 262.0
		plan.middle = 336.0
		plan.room = 446.0
		plan.height = 84.0
		plan.px = 25
		plan.pitch = 1.42
		plan.next = Rect2(506, 408, 198, 72)
		plan.next_px = 28
		plan.dots = Vector2(388, 446)
		return
	plan.foot = Vector2(588, 284)
	plan.tall = 96.0
	plan.left = 656.0
	plan.middle = 194.0
	plan.room = 456.0
	plan.height = 78.0
	plan.px = 22
	plan.pitch = 1.46
	plan.next_px = 20
	plan.next = Rect2(966, 234, 140, 44)
	plan.dots = Vector2(664, 256)


static func _plan_result(plan: Plan, portrait: bool) -> void:
	plan.foot = Vector2(196, 386) if portrait else Vector2(928, 466)
	plan.tall = 92.0 if portrait else 88.0
	plan.left = 262.0 if portrait else 984.0
	plan.middle = 334.0 if portrait else 416.0
	plan.room = 420.0 if portrait else 266.0
	plan.height = 90.0
	plan.px = 27 if portrait else 20


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_letters.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_letters.draw.connect(_draw_letters)
	_next.visible = false
	_next.pressed.connect(next_pressed.emit)
	add_child(figure)
	add_child(_letters)
	add_child(_dots)
	add_child(_next)


## 場所を替える。
func go(place: Place, portrait: bool) -> void:
	_place = place
	_portrait = portrait
	_plan = plan_for(place, portrait)
	figure.stand(_plan.tall)
	figure.position = _plan.foot
	_next.size = _plan.next.size
	_next.position = _plan.next.position
	_next.font_size = _plan.next_px
	_dots.visible = _plan.dots != Vector2.INF
	_dots.position = _plan.dots if _dots.visible else Vector2.ZERO
	_dots.repaint()
	_lay_rows()


func place() -> Place:
	return _place


## 言う。`waits` のあいだは「つぎへ」を出す。
func say(line: String, waits: bool) -> void:
	_next.visible = waits
	var bare := plain(line)
	if bare == text:
		return
	text = bare
	_inks = _ink_of(line)
	if _fade != null and _fade.is_valid():
		_fade.kill()
	_letters.modulate.a = 1.0
	_lay_rows()
	if _tween != null and _tween.is_valid():
		_tween.kill()
	var total := _length()
	if not is_visible_in_tree():
		_show_letters(total)
		return
	_show_letters(0)
	var seconds := total * CHAR_SECONDS
	figure.talk(seconds)
	_tween = create_tween()
	_tween.tween_method(_show_letters, 0, total, seconds)


## 言い終えた言葉を薄れさせて黙る。
func hush() -> void:
	_next.visible = false
	if _fade != null and _fade.is_valid():
		_fade.kill()
	_fade = create_tween()
	_fade.tween_property(_letters, "modulate:a", 0.0, FADE_SECONDS)
	_fade.tween_callback(say.bind("", false))


## 盤面のうちどこまで来たか。
func show_progress(stage: int, won: int, boards: int) -> void:
	_stage = stage
	_won = won
	_boards = boards
	_dots.repaint()


## いま覚えてほしい語の印を外した文。
static func plain(line: String) -> String:
	return line.replace(KEY_OPEN, "").replace(KEY_CLOSE, "")


## 印の中の語と、「体力」「攻撃力」に色を付ける。
static func _ink_of(line: String) -> Array[Ink]:
	var inks: Array[Ink] = []
	var bare := ""
	var ink := Ink.PLAIN
	for glyph in line.replace("\n", ""):
		if glyph == KEY_OPEN:
			ink = Ink.KEY
		elif glyph == KEY_CLOSE:
			ink = Ink.PLAIN
		else:
			bare += glyph
			inks.append(ink)
	for word: String in STAT_WORDS:
		var at := bare.find(word)
		while at >= 0:
			for i in word.length():
				inks[at + i] = STAT_WORDS[word]
			at = bare.find(word, at + word.length())
	return inks


## 行に分ける。文字の大きさ「大」や長い文で幅か高さを越えるときは、収まるまで字を縮める。
func _lay_rows() -> void:
	if _plan == null:
		return
	_px = roundi(_plan.px * (1.0 if _portrait else TextSize.factor()))
	while true:
		_rows.clear()
		for line in text.split("\n", false):
			_rows.append_array(SandText.paragraph(line, _px, _plan.room))
		if _px <= MIN_PX or _fits():
			break
		_px -= 1
	_letters.queue_redraw()


func _fits() -> bool:
	for row in _rows:
		if SandText.width_of(row, _px) > _plan.room:
			return false
	return _rows.size() * _px * _plan.pitch <= _plan.height


func _length() -> int:
	var total := 0
	for row in _rows:
		total += row.length()
	return total


func _show_letters(count: int) -> void:
	if count != _shown:
		_shown = count
		_letters.queue_redraw()


func _draw_letters() -> void:
	if _plan == null:
		return
	var palette := SandPalette.today()
	var font := TextGlyphs.ui_font()
	var pitch := _px * _plan.pitch
	var at := Vector2(_plan.left, _plan.middle - (_rows.size() - 1) * pitch * 0.5)
	at.y += _px * SandSlab.BASELINE
	var shade := Color(palette.plate_low, SHADE_ALPHA)
	var before := 0
	for row in _rows:
		var part := row.left(maxi(_shown - before, 0))
		_letters.draw_string_outline(
			font, at, part, HORIZONTAL_ALIGNMENT_LEFT, -1, _px, SHADE, shade
		)
		_write(part, at, before)
		at.y += pitch
		before += row.length()


## 1行を、同じ色の続きごとに書く。`from` は行の頭が文の何字目か。
func _write(part: String, at: Vector2, from: int) -> void:
	var palette := SandPalette.today()
	var tones: Array[Color] = [
		palette.text, palette.accent, SandPalette.health_ink, SandPalette.attack_ink
	]
	var start := 0
	while start < part.length():
		var ink := _inks[from + start]
		var end := start + 1
		while end < part.length() and _inks[from + end] == ink:
			end += 1
		at.x += SandText.line(_letters, part.substr(start, end - start), at, _px, tones[ink])
		start = end


## 勝った盤面は満ち、いまの盤面は輪で囲む。
func _paint_dots(shape: PaintedShape) -> void:
	if _plan == null:
		return
	var ci := shape.get_canvas_item()
	var accent := SandPalette.today().accent
	var radius := _plan.px * DOT_RADIUS
	for i in _boards:
		var at := Vector2(_plan.px * DOT_STEP * i, 0.0)
		var tone := accent if i < _won else Color(accent, DOT_LEFT_ALPHA)
		ShapePaint.circle(ci, at, radius, tone)
		if i == _stage:
			ShapePaint.circle(ci, at, radius * 1.9, accent, false, 1.5, true)
