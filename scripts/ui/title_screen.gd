class_name TitleScreen
extends SandScreen
## 起動して最初に出るタイトル画面(GameDesign.md 9章)。日の前に今日の砂時計が立ち、題字が砂に埋もれている。
## 画面のどこかを押すとホームへ移る。
##
## `Boot` がほかの画面より先に読むため、**カードの定義や対局の部品へつながる型を書かない**
## (起動で最初の1枚が出るまでの時間が延びる。Architecture.md 4.0.6節)。

signal start_requested
## 右下の「アカウント」を押した(GameDesign.md 14章)。開始とは別の導線。
signal account_requested

const START_TEXT := "画面を押してはじめる"
const LOADING_TEXT := "読み込み中… %d%%"
## 起動直後に、器と題字が砂の上へ現れるまで。
const INTRO_SECONDS := 0.9
const INTRO_RISE := 18.0
## シェーダーの準備で止まるコマを、現れる前に済ませる(この濃さなら見えないが、描かれはする)。
const INTRO_UNSEEN := 0.012
const INTRO_WAIT_FRAMES := 2
const BLINK_PERIOD := 2.4
const BLINK_MIN_ALPHA := 0.62
## 押した返事。砂時計がくるりと回る。
const LAUNCH_SECONDS := 0.34
const LABEL_LEAVE := 0.12

const TITLE := "砂時計アリーナ"
const PORTRAIT_TITLES: Array[String] = ["砂時計", "アリーナ"]
const EDGE := 0.14
## 題字を置く点(足元の線の中央)と大きさ。
const TITLE_AT := Vector3(640.0, 566.0, 158.0)
const PORTRAIT_TITLE_AT: Array[Vector3] = [
	Vector3(360.0, 860.0, 200.0), Vector3(360.0, 1034.0, 158.0)
]
## 砂時計の足元と高さ。
const GLASS_AT := Vector3(640.0, 541.0, 452.0)
const PORTRAIT_GLASS_AT := Vector3(360.0, 761.0, 560.0)
const START_AT := Vector2(640.0, 648.0)
const START_FONT := 22
const PORTRAIT_START_AT := Vector2(360.0, 1140.0)
const PORTRAIT_START_FONT := 30
const ACCOUNT_AT := Vector2(1224.0, 690.0)
const ACCOUNT_FONT := 18
const PORTRAIT_ACCOUNT_AT := Vector2(684.0, 1240.0)
const PORTRAIT_ACCOUNT_FONT := 26

var start_label := Label.new()
var account_button := SandWord.make("アカウント", SandWord.On.SAND)

var _started := false
var _time := 0.0
var _glass := TodayGlass.new()
var _letters := Control.new()


func _init() -> void:
	super("title")
	_letters.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_letters.draw.connect(_draw_letters)
	middle.add_child(_glass)
	middle.add_child(_letters)
	start_label.text = START_TEXT
	start_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	start_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# 明るい砂の上の濃い字なので、テーマの縁取りと影を外す(にじんで二重に見える)。
	start_label.add_theme_constant_override("outline_size", 0)
	start_label.add_theme_color_override("font_shadow_color", Color.TRANSPARENT)
	face.add_child(start_label)
	face.add_child(account_button)
	account_button.pressed.connect(func() -> void: account_requested.emit())
	var known := SpotlightMemory.recall()
	if not known.is_empty():
		SandPalette.set_today(known)


func _ready() -> void:
	apply_orientation(ScreenOrientation.is_portrait())
	settle()
	_play_intro()


func _process(delta: float) -> void:
	if _started:
		return
	_time += delta
	var beat := (cos(_time * TAU / BLINK_PERIOD) + 1.0) * 0.5
	start_label.modulate.a = lerpf(BLINK_MIN_ALPHA, 1.0, beat)


func _gui_input(event: InputEvent) -> void:
	var mouse := event as InputEventMouseButton
	if mouse != null and mouse.pressed and mouse.button_index == MOUSE_BUTTON_LEFT:
		_begin_start()


func _unhandled_key_input(event: InputEvent) -> void:
	if not visible or _started:
		return
	if event.is_pressed() and (event.is_action("ui_accept") or event.is_action("ui_select")):
		_begin_start()


## 押された返事。`Main` はこれを待ってからホームへ移る。
func play_launch() -> void:
	_glass.turn_over(LAUNCH_SECONDS)
	var tween := create_tween()
	tween.tween_property(start_label, "modulate:a", 0.0, LABEL_LEAVE)
	tween.tween_interval(LAUNCH_SECONDS - LABEL_LEAVE)
	await tween.finished


## 読み込みを終える前に押された間、開始の文言を進み具合に替える。1で元の文言へ戻す。
func show_loading(ratio: float) -> void:
	start_label.text = LOADING_TEXT % int(ratio * 100.0) if ratio < 1.0 else START_TEXT


## 押せる状態へ戻す。
func reset() -> void:
	_started = false
	_time = 0.0


func _begin_start() -> void:
	if _started:
		return
	_started = true
	start_label.modulate.a = 1.0
	SoundBank.play(SoundBank.Sfx.BUTTON)
	start_requested.emit()


func _play_intro() -> void:
	fade(INTRO_UNSEEN)
	for i in INTRO_WAIT_FRAMES:
		await get_tree().process_frame
	var tween := create_tween()
	tween.set_parallel(true)
	tween.tween_method(fade, INTRO_UNSEEN, 1.0, INTRO_SECONDS)
	(
		tween
		. tween_property(middle, "position:y", 0.0, INTRO_SECONDS)
		. from(INTRO_RISE)
		. set_trans(Tween.TRANS_CUBIC)
		. set_ease(Tween.EASE_OUT)
	)


func _compose() -> void:
	var glass := PORTRAIT_GLASS_AT if portrait else GLASS_AT
	_glass.stand(Vector2(glass.x, glass.y), glass.z)
	_letters.queue_redraw()
	var px := PORTRAIT_START_FONT if portrait else START_FONT
	start_label.add_theme_font_size_override("font_size", px)
	start_label.add_theme_color_override("font_color", SandPalette.today().ink)
	var at := PORTRAIT_START_AT if portrait else START_AT
	start_label.size = Vector2(at.x * 2.0, px * 2.0)
	start_label.position = Vector2(0.0, at.y - px * 1.4)
	account_button.place(
		PORTRAIT_ACCOUNT_AT if portrait else ACCOUNT_AT,
		PORTRAIT_ACCOUNT_FONT if portrait else ACCOUNT_FONT,
		HORIZONTAL_ALIGNMENT_RIGHT
	)


func _draw_letters() -> void:
	if not portrait:
		_draw_word(TITLE, TITLE_AT)
		return
	for i in PORTRAIT_TITLES.size():
		_draw_word(PORTRAIT_TITLES[i], PORTRAIT_TITLE_AT[i])


## 象牙色の字に、夜の色の縁。`at` は足元の線の中央と、字の大きさ。
func _draw_word(text: String, at: Vector3) -> void:
	var palette := SandPalette.today()
	var font := SandText.title_font(text)
	var px := int(at.z)
	var width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	var pen := Vector2(at.x - width * 0.5, at.y)
	var side := HORIZONTAL_ALIGNMENT_LEFT
	_letters.draw_string_outline(font, pen, text, side, -1, px, int(px * EDGE), palette.plate_low)
	_letters.draw_string(font, pen, text, side, -1, px, palette.text)
