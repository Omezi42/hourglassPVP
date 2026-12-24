class_name IntroLull
extends Control
## みんなのデッキの、並べるものがまだ無いときの場面(GameDesign.md 9章・26章)。砂丘に砂時計が1つだけ立ち、
## 読み込みのあいだは砂が落ち続ける。

signal retry_pressed

const DOTS := 3
const DOT_SECONDS := 0.5
## すぐ読めたときに、待ちの表示がちらつかないように置く間。
const WAIT_BEFORE_SHOWING := 0.25
const FADE_SECONDS := 0.2
## 器の足元・見出し・ボタン(画面の上の位置)。
const FOOT := Vector2(640.0, 438.0)
const VESSEL_TALL := 176.0
const TITLE_Y := 494.0
const TITLE_PX := 24
const RETRY := Rect2(520.0, 528.0, 240.0, 56.0)
const RETRY_PX := 20
const PORTRAIT_FOOT := Vector2(360.0, 690.0)
const PORTRAIT_VESSEL_TALL := 220.0
const PORTRAIT_TITLE_Y := 764.0
const PORTRAIT_TITLE_PX := 32
const PORTRAIT_RETRY := Rect2(190.0, 814.0, 340.0, 88.0)
const PORTRAIT_RETRY_PX := 28
## 読み終わらなかった・何も無いときの、落ちきった砂。
const FALLEN := Vector2(0.12, 0.88)

var _portrait := false
var _title := ""
var _waiting := false
var _dots := 0
var _clock := 0.0
var _stage := Control.new()
var _vessel := WaitingVessel.new()
var _words := PaintedShape.new(_paint_words)
var _retry := SandSlab.make("もう一度読み込む", RETRY.size, RETRY_PX)
var _showing: Tween


func _init() -> void:
	visible = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_retry.pressed.connect(retry_pressed.emit)
	add_child(_vessel)
	add_child(_stage)
	_stage.add_child(_words)
	_stage.add_child(_retry)
	set_process(false)


func arrange(portrait: bool) -> void:
	_portrait = portrait
	var tall := PORTRAIT_VESSEL_TALL if portrait else VESSEL_TALL
	_vessel.stand(PORTRAIT_FOOT if portrait else FOOT, tall)
	var button := PORTRAIT_RETRY if portrait else RETRY
	_retry.position = button.position
	_retry.custom_minimum_size = button.size
	_retry.size = button.size
	_retry.font_size = PORTRAIT_RETRY_PX if portrait else RETRY_PX
	_words.repaint()


## 読み込みを待つ。
func wait(title: String) -> void:
	_put(title, true, false)
	_vessel.run(true)
	_vessel.modulate.a = 0.0
	_stage.modulate.a = 0.0
	_showing = create_tween().set_parallel()
	for part: CanvasItem in [_vessel, _stage]:
		var fade := _showing.tween_property(part, "modulate:a", 1.0, FADE_SECONDS)
		fade.set_delay(WAIT_BEFORE_SHOWING)


## 待っても並ぶものが無い。`can_retry` のとき、読み直しのボタンを出す。
func rest(title: String, can_retry: bool) -> void:
	_put(title, false, can_retry)
	_vessel.hold(FALLEN)
	_vessel.modulate.a = 1.0
	_stage.modulate.a = 1.0


func leave() -> void:
	_stop()
	_vessel.run(false)
	set_process(false)
	visible = false


func _put(title: String, waiting: bool, can_retry: bool) -> void:
	_stop()
	_title = title
	_waiting = waiting
	_dots = 0
	_clock = 0.0
	_retry.visible = can_retry
	visible = true
	set_process(waiting)
	_words.repaint()


func _stop() -> void:
	if _showing != null and _showing.is_valid():
		_showing.kill()


func _process(delta: float) -> void:
	_clock += delta
	var dots := int(_clock / DOT_SECONDS) % (DOTS + 1)
	if dots != _dots:
		_dots = dots
		_words.repaint()


## 点が増えても見出しは動かさない。
func _paint_words(shape: PaintedShape) -> void:
	var palette := SandPalette.today()
	var px := PORTRAIT_TITLE_PX if _portrait else TITLE_PX
	var at := Vector2(ScreenOrientation.base_size().x * 0.5, TITLE_Y)
	if _portrait:
		at.y = PORTRAIT_TITLE_Y
	var center := HORIZONTAL_ALIGNMENT_CENTER
	var wide := SandText.line(shape, _title, at, px, palette.text, center)
	if _dots > 0:
		SandText.line(shape, ".".repeat(_dots), at + Vector2(wide * 0.5, 0.0), px, palette.text)
