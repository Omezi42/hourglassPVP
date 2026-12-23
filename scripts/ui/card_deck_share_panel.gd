class_name CardDeckSharePanel
extends SandWindow
## デッキの受け渡しの窓(GameDesign.md 9章)。上の語で「渡す」と「受け取る」を切り替える。
##
## 「渡す」は、デッキ表の絵とデッキコードを並べる。絵は `SubViewport` の中の `CardDeckSheet` をそのまま映したもので、
## 書き出す画像と同じ実体。コードは8桁の数字で、中身はサーバーへ預ける(`DeckCodeService`)。発行は押したときだけ行う
## (開くたびに預けると、使われないコードが増え続けるため)。
##
## 「受け取る」は編集中のデッキを置き換えるため、渡す操作とは面を分け、入れ替える前に確かめる。

signal loaded(deck: Array)

enum Face { SEND, RECEIVE }

const WIDE := 1000.0
const TITLE := "デッキの共有"
const FACES := ["渡す", "受け取る"]
const PICTURE := 548.0
const COLUMN_GAP := 40.0
const HOLES := 58.0
const SEND_NOTE := "デッキコードを送ると、相手が同じデッキを読み込めます。"
const NOT_FULL := "%d枚そろうと、コードを発行できます。"
const ISSUE := "コードを発行"
const ISSUING := "発行しています"
const COPY := "コードをコピー"
const COPIED := "コードとリンクをコピーしました"
const COPY_FAILED := "コピーできませんでした。もう一度押してください"
const ISSUE_FAILED := "コードを発行できませんでした"
const OFFLINE := "通信に失敗しました。接続を確かめてください"
const COPY_IMAGE := "画像をコピー"
const SAVE_IMAGE := "画像を保存"
const DRAWING := "画像を作っています"
const FILE_NAME := "hourglass_%s.png"
const FILE_STEM := "deck"
const RECEIVE_NOTE := "受け取った%d桁のコードを入れてください。貼り付けもできます。"
const RECEIVE_LEFT := 524.0
const KEY := Vector2(100.0, 54.0)
const PORTRAIT_KEY := Vector2(140.0, 52.0)
const LOAD := "読み込む"
const LOADING := "読み込んでいます"
const DIGITS_LEFT := "あと%d桁"
const LOAD_FAILED := "このコードは読み込めませんでした"
const PROMPT := "デッキコード"
const REPLACE_TITLE := "デッキを入れ替えますか"
const REPLACE_NOTE := "編集中の内容が、このコードのデッキに入れ替わります。保存するまで元のデッキは残ります。"
const REPLACE := "入れ替える"
const KEEP := "やめる"
## 札の面を焼き終えてから、地形も描き終わるまで見本を描き直すコマ数。
const SHEET_FRAMES := 4

var _shown := Face.SEND
var _deck: Array = []
var _deck_name := ""
## 発行済みのコード。画像を出すためだけに発行はしない(通信が要るため)。
var _code := ""
var _typed := ""
var _said := ""
var _busy := false
## 見本を描かせた回数(重ねて描かせたとき、先に終わったほうが止めないため)。
var _drawing := 0
## 引けたが、まだ入れ替えを確かめていないデッキ。
var _pending: Array = []
var _viewport := SubViewport.new()
var _sheet := CardDeckSheet.new()
var _image_note: SandNote
var _note: SandNote
var _holes: CodeTiles
var _keys: NumberPad
var _confirm := ConfirmModal.new()


func _init() -> void:
	super()
	title = TITLE
	wide = WIDE
	_viewport.disable_3d = true
	_viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	_viewport.size = Vector2i(CardDeckSheet.SHEET_SIZE)
	_viewport.add_child(_sheet)
	add_child(_viewport)


func _ready() -> void:
	super()
	add_child(_confirm)
	_confirm.confirmed.connect(_on_replace)
	_confirm.cancelled.connect(func() -> void: _pending = [])


func open(deck: Array, deck_name: String) -> void:
	_deck = deck
	_deck_name = deck_name
	_code = ""
	_typed = ""
	_said = ""
	_pending = []
	_busy = false
	_shown = Face.SEND
	rise()
	_draw_sheet()


func _fill() -> void:
	body.add_child(words(FACES, _shown, 0.0, _show_face))
	gap(UiPalette.S1)
	if _shown == Face.SEND:
		_fill_send()
	else:
		_fill_receive()


func _show_face(face: int) -> void:
	_shown = face as Face
	_said = ""
	refill()
	if _shown == Face.RECEIVE:
		_holes.input.grab_focus()


func _columns() -> BoxContainer:
	var box := BoxContainer.new()
	box.vertical = portrait
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_theme_constant_override("separation", px(ROW_GAP) if portrait else int(COLUMN_GAP))
	body.add_child(box)
	return box


func _column(box: BoxContainer) -> VBoxContainer:
	var column := VBoxContainer.new()
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_theme_constant_override("separation", px(ROW_GAP))
	box.add_child(column)
	return column


func _write(column: Container, text: String, broad: float, quiet := false) -> SandNote:
	var palette := SandPalette.today()
	var base := CAPTION_PX if quiet else UiPalette.T_BODY
	var note := SandNote.new(text, px(base), palette.soft if quiet else palette.text, broad)
	column.add_child(note)
	return note


func _make_holes(broad: float) -> CodeTiles:
	var holes := CodeTiles.new()
	holes.digits = DeckCodeService.CODE_LENGTH
	holes.custom_minimum_size = Vector2(broad, px(HOLES))
	return holes


# --- 渡す ---------------------------------------------------------------


func _fill_send() -> void:
	var box := _columns()
	var left := _column(box)
	var broad := room() if portrait else PICTURE
	var picture := TextureRect.new()
	picture.texture = _viewport.get_texture()
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.custom_minimum_size = CardDeckSheet.SHEET_SIZE * broad / CardDeckSheet.SHEET_SIZE.x
	left.add_child(picture)
	left.add_child(_image_words(broad))
	_image_note = _write(left, "", broad, true)
	var right := _column(box)
	var rest := room() if portrait else room() - PICTURE - COLUMN_GAP
	var full := _deck.size() == MatchState.DECK_SIZE
	_write(right, SEND_NOTE if full else NOT_FULL % MatchState.DECK_SIZE, rest)
	var holes := _make_holes(rest)
	holes.code = _code
	right.add_child(holes)
	_note = _write(right, _said, rest, true)
	set_go(ISSUE if _code.is_empty() else COPY, _on_code)
	allow_go(full and not _busy)


## 絵の下に並べる、画像の渡し方。ブラウザのほかでは画像をクリップボードへ置けないため、保存だけを出す。
func _image_words(broad: float) -> Control:
	var strip := Control.new()
	strip.custom_minimum_size = Vector2(broad, SandChoice.row())
	strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var at := Vector2(0.0, SandChoice.row() * 0.5 + px(SIDE_PX) * BASELINE)
	for to_clipboard: bool in [true, false]:
		if to_clipboard and not ImageShare.can_copy():
			continue
		var word := SandWord.make(COPY_IMAGE if to_clipboard else SAVE_IMAGE, SandWord.On.NIGHT)
		word.pressed.connect(_on_image.bind(to_clipboard))
		word.place(at, px(SIDE_PX), HORIZONTAL_ALIGNMENT_LEFT, SandChoice.reach(px(SIDE_PX), unit))
		strip.add_child(word)
		at.x += word.size.x + px(SIDE_GAP)
	return strip


## 表を組み直して描く。見本も書き出しもこの絵を使う。
func _draw_sheet() -> void:
	_drawing += 1
	var mine := _drawing
	_sheet.show_deck(_deck, _deck_name, _code)
	_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	await StillBaker.finish()
	for i in SHEET_FRAMES:
		await get_tree().process_frame
	if mine == _drawing:
		_viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED


func _on_image(to_clipboard: bool) -> void:
	if _busy:
		return
	_busy = true
	_image_note.text = DRAWING
	await _draw_sheet()
	await RenderingServer.frame_post_draw
	var stem := _deck_name.strip_edges()
	var file := FILE_NAME % (stem if not stem.is_empty() else FILE_STEM)
	ImageShare.share_png(_viewport.get_texture().get_image(), file, to_clipboard, _on_image_done)


func _on_image_done(_ok: bool, message: String) -> void:
	_busy = false
	if _shown == Face.SEND:
		_image_note.text = message


## 発行済みならコピーだけ、未発行なら発行してそのままコピーする(渡すまでを1回で終える)。
## 同じ構築なら `DeckCodeService` が同じ番号を返すため、押し直しても預けたものは増えない。
func _on_code() -> void:
	if _busy:
		return
	if not _code.is_empty():
		_copy_code()
		return
	_busy = true
	allow_go(false, ISSUING)
	var error := OFFLINE
	var code := ""
	if await NetSession.sign_in():
		code = await DeckCodeService.publish(NetSession.client, _deck, _deck_name)
		error = ISSUE_FAILED if code.is_empty() else ""
	_busy = false
	_code = code
	_said = error
	if _shown == Face.SEND:
		refill()
	if code.is_empty():
		return
	# 発行した番号は画像にも載せる。
	_draw_sheet()
	_copy_code()


func _copy_code() -> void:
	TextCopy.copy(DeckCodeService.share_text(_code), _on_copied)


## 発行を待つ間に押した操作の効き目が切れると、ブラウザはコピーを断る。もう一度押せば通る。
func _on_copied(ok: bool) -> void:
	_said = COPIED if ok else COPY_FAILED
	if _shown == Face.SEND:
		_note.text = _said


# --- 受け取る -----------------------------------------------------------


func _fill_receive() -> void:
	var box := _columns()
	var left := _column(box)
	var broad := room() if portrait else RECEIVE_LEFT
	_write(left, RECEIVE_NOTE % DeckCodeService.CODE_LENGTH, broad)
	_holes = _make_holes(broad)
	left.add_child(_holes)
	_holes.make_editable(PROMPT)
	_holes.type(_typed)
	_holes.code_changed.connect(_on_typed)
	_holes.submitted.connect(_on_load)
	_note = _write(left, _said, broad, true)
	_keys = NumberPad.make(_holes, PORTRAIT_KEY * unit if portrait else KEY, 3)
	_keys.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.add_child(_keys)
	set_go(LOAD, _on_load)
	_refresh_load()


func _on_typed(code: String) -> void:
	_typed = code
	_note.text = ""
	_refresh_load()


func _refresh_load() -> void:
	var lack := DeckCodeService.CODE_LENGTH - _typed.length()
	allow_go(lack <= 0 and not _busy, DIGITS_LEFT % lack if lack > 0 else "")


func _on_load() -> void:
	if _busy or DeckCodeService.normalize(_typed).is_empty():
		return
	_set_loading(true)
	var error := OFFLINE
	var deck: Array = []
	if await NetSession.sign_in():
		deck = await DeckCodeService.fetch(NetSession.client, _typed)
		error = LOAD_FAILED if deck.is_empty() else ""
	_set_loading(false)
	if _shown != Face.RECEIVE or not is_open():
		return
	_note.text = error
	if not deck.is_empty():
		_pending = deck
		_confirm.open_confirm(REPLACE_TITLE, REPLACE_NOTE, REPLACE, KEEP)


func _set_loading(loading: bool) -> void:
	_busy = loading
	_holes.set_editable(not loading)
	_keys.set_disabled(loading)
	if loading:
		allow_go(false, LOADING)
	else:
		_refresh_load()


func _on_replace() -> void:
	var deck := _pending
	_pending = []
	loaded.emit(deck)
	close()
