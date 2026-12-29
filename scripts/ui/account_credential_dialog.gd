class_name AccountCredentialDialog
extends SandWindow
## IDとパスワードを入れる窓(GameDesign.md 14章)。入力を渡すだけで、通信は画面側が行い `finish()` で結果を返す。

signal submitted(mode: Mode, login_id: String, password: String)

enum Mode { REGISTER, LOGIN }

const WIDE := 560.0
const CAPTION := 110.0
const FIELD_TALL := 42.0
const TITLES := ["IDを登録する", "登録済みのIDで入る"]
const GOES := ["登録する", "ログイン"]
const WORKING := ["登録しています", "ログインしています"]
const ID_HINT := "英数字・記号(3〜20文字)"
const PASSWORD_HINT := "6文字以上"
const REGISTER_NOTE := "パスワードを忘れると、もとに戻せません。いまの記録と砂金はそのまま引き継ぎます。"
const LOGIN_NOTE := "いまのゲストの記録とデッキと%sは、あとから取り戻せなくなります。" + "残したいときは、先に「IDを登録する」を使ってください。"
const CANCEL := "やめる"

var mode := Mode.REGISTER
var _id := ""
var _password := ""
var _note := ""
var _error := ""
var _busy := false


func _init() -> void:
	super()
	wide = WIDE


## `guest_currency` はゲストのままログインするときに失う砂金。負ならゲストではない。
func open(p_mode: Mode, guest_currency: int) -> void:
	mode = p_mode
	title = TITLES[mode]
	_id = ""
	_password = ""
	_error = ""
	_busy = false
	_note = REGISTER_NOTE
	if mode == Mode.LOGIN:
		_note = "" if guest_currency < 0 else LOGIN_NOTE % CurrencyRules.label_text(guest_currency)
	rise()


## 通信の結果を受け取る。成功なら閉じ、失敗なら理由を出して入力を残す。
func finish(error: String) -> void:
	_busy = false
	_error = error
	if error.is_empty():
		close()
	else:
		refill()


func _fill() -> void:
	hide_close()
	var login := _add_field("ID", ID_HINT, _id, func(text: String) -> void: _id = text)
	login.max_length = FirebaseAuth.ID_MAX_LENGTH
	var password := _add_field(
		"パスワード", PASSWORD_HINT, _password, func(text: String) -> void: _password = text
	)
	password.secret = true
	if not _note.is_empty():
		say(_note, CAPTION_PX, true)
	if not _error.is_empty():
		say(_error).color = SandPalette.danger
	set_side(CANCEL, dismiss)
	set_go(GOES[mode], _on_submit)
	if _busy:
		allow_go(false, WORKING[mode])


func _add_field(caption: String, hint: String, now: String, store: Callable) -> LineEdit:
	var edit := LineEdit.new()
	edit.text = now
	edit.placeholder_text = hint
	edit.custom_minimum_size = Vector2(room() - px(CAPTION), px(FIELD_TALL))
	edit.editable = not _busy
	SandField.dress(edit, px(UiPalette.T_BODY))
	edit.text_changed.connect(store)
	edit.text_submitted.connect(func(_text: String) -> void: _on_submit())
	MobileTextInput.wire(edit, caption)
	pair(caption, CAPTION, edit)
	return edit


## 通信の途中では閉じない。
func can_leave() -> bool:
	return not _busy


func _on_submit() -> void:
	if _busy:
		return
	_busy = true
	_error = ""
	refill()
	submitted.emit(mode, _id, _password)
