class_name DeckPlank
extends Control
## デッキ編集の板(GameDesign.md 9章「デッキ編集」)。左にデッキ名(押すと書き換え)、中央に30枚まで満ちていく
## 砂の溝と枚数、右に「保存する」。枚数はここだけが示す。

signal save_pressed

const RECT := Rect2(0.0, 426.0, 1280.0, 100.0)
const PORTRAIT_RECT := Rect2(0.0, 706.0, 720.0, 170.0)
const LIP := 10.0
## 砂に埋まらずに見えている高さ。
const SEEN := 74.0
const PORTRAIT_SEEN := 134.0
const SAVE := "保存する"
const SHORT := "あと%d枚"
const SAVE_WIDTH := 300.0
const SAVE_SLANT := 34.0
const PORTRAIT_SAVE_WIDTH := 264.0
const SAVE_TRACKING := 3.0
const SAVE_PX := Vector2i(32, 38)
const SAVE_NOTE_PX := Vector2i(14, 21)
## 「あと◯枚」を添えたときの、「保存する」と1行の足元(面の中央から)。
const SAVE_BASE := Vector2(-1.0, 6.0)
const SAVE_NOTE_BASE := Vector2(21.0, 40.0)
const NAME_BOX := Rect2(48.0, 12.0, 270.0, 40.0)
const PORTRAIT_NAME_BOX := Rect2(20.0, 6.0, 420.0, 50.0)
const NAME_PX := Vector2i(24, 32)
const GROOVE := Rect2(352.0, 27.0, 420.0, 16.0)
const PORTRAIT_GROOVE := Rect2(28.0, 95.0, 402.0, 16.0)
const COUNT_AT := Vector2(792.0, 45.0)
const PORTRAIT_COUNT_AT := Vector2(28.0, 86.0)
const COUNT_PX := Vector2i(32, 32)
const REST_PX := Vector2i(16, 21)
const REST := " / %d枚"
const UNDERLINE := 1.5
const UNDERLINE_ALPHA := 0.55
const PUNCH := 0.3
const PUNCH_SECONDS := 0.24
const GLOW_SECONDS := 0.7
const POUR_SECONDS := 0.2

var _portrait := false
var _count := 0
var _name := LineEdit.new()
var _groove := SandGroove.new()
var _number := PaintedShape.new(_paint_count)
var _save := SandGo.new()
var _pour: Tween
var _punch: Tween
var _glow: Tween


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_name.max_length = CardDeckSave.NAME_LIMIT
	_name.placeholder_text = "デッキ名"
	_name.caret_blink = true
	MobileTextInput.wire(_name, "デッキ名")
	# 決めたら入力から抜ける(抜けないと、続けて押した一覧の操作が名前に入る)。
	_name.text_submitted.connect(func(_text: String) -> void: _name.release_focus())
	_groove.danger = 0.0
	_save.title = SAVE
	_save.pressed.connect(save_pressed.emit)
	for part: CanvasItem in [_groove, _number, _name, _save]:
		add_child(part)


func arrange(portrait: bool) -> void:
	_portrait = portrait
	var rect := PORTRAIT_RECT if portrait else RECT
	position = rect.position
	size = rect.size
	_dress_name(PORTRAIT_NAME_BOX if portrait else NAME_BOX)
	var groove := PORTRAIT_GROOVE if portrait else GROOVE
	_groove.position = groove.position
	_groove.size = groove.size
	_number.position = PORTRAIT_COUNT_AT if portrait else COUNT_AT
	_number.repaint()
	var wide := PORTRAIT_SAVE_WIDTH if portrait else SAVE_WIDTH
	_save.position = Vector2(size.x - wide, 0.0)
	_save.size = Vector2(wide, size.y)
	_save.slant = SAVE_SLANT
	_save.title_px = _px(SAVE_PX)
	_save.note_px = _px(SAVE_NOTE_PX)
	_save.text_height = PORTRAIT_SEEN if portrait else SEEN
	_save.title_base = SAVE_BASE.y if portrait else SAVE_BASE.x
	_save.note_base = SAVE_NOTE_BASE.y if portrait else SAVE_NOTE_BASE.x
	_save.tracking = SAVE_TRACKING
	_save.queue_redraw()
	queue_redraw()


func deck_name() -> String:
	return _name.text


func set_deck_name(text: String) -> void:
	_name.text = text


## 入れた枚数。`moving` のとき、溝の砂が増減して数字が跳ねる。
func show_count(count: int, moving: bool) -> void:
	var full := count == MatchState.DECK_SIZE
	var filled := full and _count != count and moving
	_count = count
	_number.repaint()
	_save.disabled = not full
	_save.note = "" if full else SHORT % (MatchState.DECK_SIZE - count)
	_save.queue_redraw()
	_stop(_pour)
	var ratio := count / float(MatchState.DECK_SIZE)
	if not moving:
		_groove.ratio = ratio
		return
	_pour = create_tween().set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	_pour.tween_property(_groove, "ratio", ratio, POUR_SECONDS)
	punch()
	if filled:
		_stop(_glow)
		_glow = create_tween()
		_glow.tween_property(_groove, "flash", 0.0, GLOW_SECONDS).from(1.0)


## 枚数の字を跳ねさせる(30枚に達していて入らないときの返事にも使う)。
func punch() -> void:
	_stop(_punch)
	_punch = create_tween()
	_punch.tween_method(
		func(value: float) -> void: _number.scale = Vector2.ONE * (1.0 + PUNCH * value),
		1.0,
		0.0,
		PUNCH_SECONDS
	)


## 溝の砂の端(画面の上)。
func sand_edge() -> Vector2:
	return _groove.edge_global()


func _px(pair: Vector2i) -> int:
	return pair.y if _portrait else pair.x


## 名前は、囲わずに下線だけを引いた字の入力にする。
func _dress_name(box: Rect2) -> void:
	var palette := SandPalette.today()
	_name.position = box.position
	_name.size = box.size
	_name.add_theme_font_size_override("font_size", _px(NAME_PX))
	_name.add_theme_color_override("font_color", palette.text)
	_name.add_theme_color_override("caret_color", palette.accent)
	_name.add_theme_color_override("font_placeholder_color", Color(palette.soft, UNDERLINE_ALPHA))
	_name.add_theme_color_override("selection_color", Color(palette.accent, 0.35))
	for state: String in ["normal", "focus", "read_only"]:
		var line := StyleBoxFlat.new()
		line.bg_color = Color.TRANSPARENT
		var focused := state == "focus"
		line.border_color = Color(palette.accent, 1.0 if focused else UNDERLINE_ALPHA)
		line.border_width_bottom = 2
		line.content_margin_left = 8.0
		line.content_margin_right = 8.0
		_name.add_theme_stylebox_override(state, line)


func _draw() -> void:
	var plank := Rect2(Vector2.ZERO, size)
	SandSlab.draw_plank(get_canvas_item(), plank, SandPalette.today(), LIP)


func _paint_count(shape: PaintedShape) -> void:
	var palette := SandPalette.today()
	var wide := SandText.line(shape, str(_count), Vector2.ZERO, _px(COUNT_PX), palette.text)
	var rest := REST % MatchState.DECK_SIZE
	SandText.line(shape, rest, Vector2(wide, 0.0), _px(REST_PX), palette.accent)


static func _stop(tween: Tween) -> void:
	if tween != null and tween.is_valid():
		tween.kill()
