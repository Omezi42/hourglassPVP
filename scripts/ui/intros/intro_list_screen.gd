class_name IntroListScreen
extends SandScreen
## みんなのデッキの一覧(GameDesign.md 26章 / Architecture.md 10.14節)。#デッキ紹介 に紹介されたデッキが、
## 1件1本の尾根になって新しい順に並ぶ。

signal back_pressed
signal picked(intro: Dictionary)

const POSE := "intros"
const TITLE := "みんなのデッキ"
const NOTE := "Discordの #デッキ紹介 に紹介されたデッキ"
const LOADING := "読み込んでいます"
const FAILED := "読み込めませんでした"
const EMPTY := "まだ紹介されたデッキがありません"
const BACK_AT := Vector2(56.0, 60.0)
const BACK_PX := 34
const NOTE_AT := Vector2(1224.0, 56.0)
const NOTE_PX := 17
const PORTRAIT_BACK_AT := Vector2(30.0, 80.0)
const PORTRAIT_BACK_PX := 44
const PORTRAIT_NOTE_AT := Vector2(33.0, 124.0)
const PORTRAIT_NOTE_PX := 22

## 紹介を読む口: `func() -> Variant`(読めなければ null)。撮影と検査で差し替える。
var source := _fetch
var _looks: Array[IntroRidge.Look] = [IntroRidge.Look.landscape(), IntroRidge.Look.portrait()]
var _back := SandWord.make_back(TITLE)
var _sand := IntroSand.new()
var _dunes := IntroDunes.new(_sand)
var _lull := IntroLull.new()
## 読み込みの回の識別。開き直したときに、古い結果は捨てる。
var _generation := 0


func _init() -> void:
	super(POSE)
	visible = false
	for part: Control in [_sand, _dunes, _lull, _back]:
		face.add_child(part)
	face.draw.connect(_draw_note)


func _ready() -> void:
	_back.pressed.connect(back_pressed.emit)
	_dunes.picked.connect(picked.emit)
	_lull.retry_pressed.connect(open)
	apply_orientation(ScreenOrientation.is_portrait())


## 読み直して並べる。
func open() -> void:
	_generation += 1
	var generation := _generation
	_dunes.show_intros([], false)
	_lull.wait(LOADING)
	var loaded: Variant = await source.call()
	if generation != _generation or not is_inside_tree():
		return
	if not loaded is Array:
		_lull.rest(FAILED, true)
	elif (loaded as Array).is_empty():
		_lull.rest(EMPTY, false)
	else:
		_lull.leave()
		_dunes.show_intros(loaded, true)


static func _fetch() -> Variant:
	if not await NetSession.sign_in():
		return null
	return await DeckIntroService.fetch_recent(NetSession.client)


func _compose() -> void:
	if not is_node_ready():
		return
	if portrait:
		_back.place(PORTRAIT_BACK_AT, PORTRAIT_BACK_PX)
	else:
		_back.place(BACK_AT, BACK_PX)
	var look := _looks[1 if portrait else 0]
	_sand.prepare(look)
	_dunes.arrange(look, portrait)
	_lull.arrange(portrait)
	face.queue_redraw()


func _draw_note() -> void:
	var soft := SandPalette.today().soft
	if portrait:
		SandText.line(face, NOTE, PORTRAIT_NOTE_AT, PORTRAIT_NOTE_PX, soft)
	else:
		SandText.line(face, NOTE, NOTE_AT, NOTE_PX, soft, HORIZONTAL_ALIGNMENT_RIGHT)
