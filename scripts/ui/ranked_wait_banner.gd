class_name RankedWaitBanner
extends Control
## ランクマッチを待機したまま他の画面にいる間、下端中央へ出す板(GameDesign.md 11章)。小さな砂時計の砂が落ち続ける。
## どの画面で出すかは `Main` が決め、ここは中身と短い知らせだけを持つ。

signal open_pressed
signal cancel_pressed

const SIZE := Vector2(548.0, 58.0)
const PORTRAIT_SIZE := Vector2(680.0, 86.0)
const BOTTOM := 14.0
const PX := 19
const PORTRAIT_PX := 25
## 器の足元・文の左端・「待機画面へ」と「やめる」の右端(板の左上から)。
const VESSEL_X := 32.0
const TEXT_X := 58.0
const OPEN_RIGHT := 440.0
const CANCEL_RIGHT := 526.0
const VESSEL_TALL := 46.0
const PORTRAIT_VESSEL_X := 44.0
const PORTRAIT_TEXT_X := 78.0
const PORTRAIT_OPEN_RIGHT := 538.0
const PORTRAIT_CANCEL_RIGHT := 654.0
const PORTRAIT_VESSEL_TALL := 66.0
const PORTRAIT_REACH := Vector2(12.0, 26.0)
const VESSEL_BOTTOM := 6.0
const CORNER := 4.0
const SHADOW := Vector2(3.0, 5.0)
const SHADOW_ALPHA := 0.4
const EDGE := 1.5
const EDGE_ALPHA := 0.75
const WAITING := "ランクマッチ待機中"
const CLOCK_GAP := 14.0
const FOUND := "相手が見つかりました"
const OPEN := "待機画面へ"
const CANCEL := "やめる"
const FLASH_SECONDS := 2.0
## 他の画面にいる間に相手が見つかったとき、帯で知らせてから対局へ移るまでの間。待機画面の「とどまる」もこの値。
const FOUND_NOTICE_SECONDS := 1.0
const ENDED_SECONDS := 3.0
const MSEC_PER_SECOND := 1000

var _started_msec := 0
## 知らせを出している間は経過時間で上書きしない。
var _note := ""
var _note_until_msec := 0
var _found := false
## 知らせを消したあと板ごと隠す(待機が終わった)。
var _hide_after_note := false
var _shown_clock := ""
var _board := PaintedShape.new(_paint_board)
var _words := PaintedShape.new(_paint_words)
var _vessel := WaitingVessel.new()
var _open := SandWord.make(OPEN, SandWord.On.NIGHT)
var _cancel := SandWord.make(CANCEL, SandWord.On.NIGHT)
var _fade: Tween
var _portrait := false


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	for part: CanvasItem in [_board, _vessel, _words, _open, _cancel]:
		add_child(part)


func _ready() -> void:
	anchor_left = 0.5
	anchor_right = 0.5
	anchor_top = 1.0
	anchor_bottom = 1.0
	_open.pressed.connect(open_pressed.emit)
	_cancel.pressed.connect(cancel_pressed.emit)
	apply_orientation(_portrait)
	set_process(false)


func apply_orientation(portrait: bool) -> void:
	_portrait = portrait
	if not is_node_ready() and not is_inside_tree():
		return
	var area := PORTRAIT_SIZE if portrait else SIZE
	offset_left = -area.x * 0.5
	offset_right = area.x * 0.5
	offset_bottom = -BOTTOM
	offset_top = offset_bottom - area.y
	var px := PORTRAIT_PX if portrait else PX
	var line := area.y * 0.5 + px * SandWord.BASELINE
	var right := HORIZONTAL_ALIGNMENT_RIGHT
	var reach := PORTRAIT_REACH if portrait else SandWord.REACH
	_open.place(Vector2(PORTRAIT_OPEN_RIGHT if portrait else OPEN_RIGHT, line), px, right, reach)
	_cancel.place(
		Vector2(PORTRAIT_CANCEL_RIGHT if portrait else CANCEL_RIGHT, line), px, right, reach
	)
	var foot := Vector2(PORTRAIT_VESSEL_X if portrait else VESSEL_X, area.y - VESSEL_BOTTOM)
	_vessel.stand(foot, PORTRAIT_VESSEL_TALL if portrait else VESSEL_TALL)
	_board.repaint()
	_words.repaint()


## 待機を始めた時刻(`Time.get_ticks_msec()`)から経過時間を数える。
func begin(started_msec: int) -> void:
	_started_msec = started_msec
	_note = ""
	_found = false
	_hide_after_note = false
	_set_running(true)
	_board.repaint()


## 板を出す・隠す。知らせを出している間は隠さない(失敗の文言を読ませるため)。
func set_shown(shown: bool) -> void:
	if not shown and _hide_after_note and _note_active():
		return
	visible = shown
	set_process(shown)


func flash(text: String) -> void:
	_show_note(text, FLASH_SECONDS)


## 相手が見つかった知らせ。入口が消えて空いた板の中央へ、砂色の文字で出す。
func show_found() -> void:
	_found = true
	_set_running(false)
	_show_note(FOUND, FLASH_SECONDS)
	SoundBank.play(SoundBank.Sfx.MATCH_START)
	if _fade != null:
		_fade.kill()
	_words.modulate.a = 0.0
	_fade = create_tween()
	_fade.tween_property(_words, "modulate:a", 1.0, UiPalette.DUR_SHOW)


## 待機が終わった。いま出ていれば文言を少し見せてから消える。
func show_ended(text: String) -> void:
	if not visible or text.is_empty():
		set_shown(false)
		return
	_hide_after_note = true
	_set_running(false)
	_show_note(text, ENDED_SECONDS)


func _show_note(text: String, seconds: float) -> void:
	_note = text
	_note_until_msec = Time.get_ticks_msec() + int(seconds * MSEC_PER_SECOND)
	_open.visible = _running() and _note.is_empty()
	_cancel.visible = _open.visible
	_words.repaint()


func _note_active() -> bool:
	return not _note.is_empty() and Time.get_ticks_msec() < _note_until_msec


func _running() -> bool:
	return not _found and not _hide_after_note


func _set_running(on: bool) -> void:
	_vessel.visible = not _found
	_vessel.run(on)
	_open.visible = on
	_cancel.visible = on


func _process(_delta: float) -> void:
	if _note_active():
		return
	if _hide_after_note:
		_hide_after_note = false
		set_shown(false)
		return
	if not _note.is_empty() and _running():
		_note = ""
		_set_running(true)
	var clock := _clock()
	if _running() and clock != _shown_clock:
		_words.repaint()


func _clock() -> String:
	return RankedWaitLine.clock(RankedWaitLine.elapsed_seconds(_started_msec))


func _paint_board(shape: PaintedShape) -> void:
	var palette := SandPalette.today()
	var ci := shape.get_canvas_item()
	var face := Rect2(Vector2.ZERO, PORTRAIT_SIZE if _portrait else SIZE)
	var cast := Rect2(face.position + SHADOW, face.size)
	UiKit.fill(ci, UiKit.rr(cast, CORNER), Color(palette.plate_low, SHADOW_ALPHA))
	UiKit.vgrad(
		ci, UiKit.rr(face, CORNER), [[0.0, palette.plate_top], [1.0, palette.plate_low]], true
	)
	shape.draw_rect(
		Rect2(face.position, Vector2(face.size.x, EDGE)), Color(palette.accent, EDGE_ALPHA)
	)


func _paint_words(shape: PaintedShape) -> void:
	var palette := SandPalette.today()
	var area := PORTRAIT_SIZE if _portrait else SIZE
	var px := PORTRAIT_PX if _portrait else PX
	var line := area.y * 0.5 + px * SandWord.BASELINE
	var at := Vector2(PORTRAIT_TEXT_X if _portrait else TEXT_X, line)
	if not _note.is_empty():
		var room := area.x - at.x - px
		if _found:
			at.x = area.x * 0.5
			SandText.line(shape, _note, at, px, palette.accent, HORIZONTAL_ALIGNMENT_CENTER)
		else:
			SandText.line(shape, _note, at, px, palette.text, HORIZONTAL_ALIGNMENT_LEFT, room)
		return
	at.x += SandText.line(shape, WAITING, at, px, palette.text) + CLOCK_GAP
	_shown_clock = _clock()
	SandText.line(shape, _shown_clock, at, px, palette.accent)
