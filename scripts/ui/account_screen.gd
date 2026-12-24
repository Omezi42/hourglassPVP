class_name AccountScreen
extends SandScreen
## アカウント画面(GameDesign.md 14章 / Architecture.md 10.5節)。空に自分(`AccountFace`)と見た目の一覧(`AccountLooks`)、
## 板にIDの登録とログイン、砂に対局での見え方(`AccountSample`)。選んだものはその場で保存する。

signal back_pressed
signal stats_requested
## 表示名・残高・アイコン・称号が変わった。ホーム画面が購読する。
signal profile_changed

const TITLE := "アカウント"
const STATS := "戦績を見る"
const REGISTER := "IDを登録する"
const REGISTER_NOTE := "ほかの端末でも続きから遊べます"
const LOGIN := "登録済みのIDで入る"
const LOGOUT := "ログアウト"
const MEMBER := "ID: %s でログイン中"
const GUEST_WARNING := "このブラウザのデータを消すと、\nいまの記録とデッキと砂金は失われます"
const MEMBER_NOTE := "ほかの端末でも、同じIDとパスワードで続きから遊べます"
const OFFLINE := "接続できないため、登録もログインもできません"
const NOT_SAVED := "保存できませんでした。接続を確認してください"
## 選んでから保存するまでの待ち。続けて選び直したときに書き込みを重ねない。
const SAVE_DELAY := 0.5

var _plan := Plan.new()
var _icon := UserProfileLibrary.DEFAULT_ICON_ID
var _title := UserProfileLibrary.DEFAULT_TITLE_ID
var _mat := PlaymatLibrary.DEFAULT_ID
var _busy := false
var _online := true
var _saving := false
var _save_again := false
var _save_failed := false
var _back := SandWord.make_back(TITLE)
var _stats := SandWord.make(STATS, SandWord.On.NIGHT)
var _money := SandMoney.new()
var _me := AccountFace.new()
var _looks := AccountLooks.new()
var _sample := AccountSample.new()
var _main := SandSlab.make(REGISTER, Vector2.ZERO, UiPalette.T_BODY, SandSlab.Kind.MAIN)
var _side := SandSlab.make(LOGIN, Vector2.ZERO, UiPalette.T_BODY, SandSlab.Kind.SIDE)
## 縦では板を1枚にして、ログインは砂の上の字にする。
var _login := SandWord.make(LOGIN, SandWord.On.SAND)
var _logout := SandWord.make(LOGOUT, SandWord.On.SAND)
var _notes := PaintedShape.new(_paint_notes)
var _dialog := AccountCredentialDialog.new()
var _save_timer := Timer.new()


## 横と縦の座標の組。字の位置は足元の線。
class Plan:
	extends RefCounted
	var back_at := Vector2(56.0, 60.0)
	var back_px := 34
	var money_at := Vector2(1224.0, 48.0)
	var money_px := Vector2i(24, 15)
	var stats_gap := 44.0
	var stats_foot := 54.0
	var stats_px := 18
	var main := Rect2(44.0, 456.0, 790.0, 96.0)
	var side := Rect2(848.0, 456.0, 392.0, 96.0)
	var main_px := 46
	var note_px := 17
	var side_px := 21
	var member_at := Vector2(56.0, 512.0)
	var member_px := 28
	var warn_at := Vector2(790.0, 612.0)
	var warn_px := 16
	var warn_room := 440.0
	var warn_leading := 25.0
	var foot_at := Vector2(1224.0, 694.0)
	var foot_px := 18
	var reach := SandWord.REACH


static func _portrait_plan() -> Plan:
	var plan := Plan.new()
	plan.back_at = Vector2(30.0, 80.0)
	plan.back_px = 44
	plan.money_at = Vector2(688.0, 64.0)
	plan.money_px = Vector2i(32, 21)
	plan.stats_gap = 34.0
	plan.stats_foot = 74.0
	plan.stats_px = 24
	plan.main = Rect2(24.0, 772.0, 672.0, 124.0)
	plan.main_px = 54
	plan.note_px = 22
	plan.member_at = Vector2(40.0, 846.0)
	plan.member_px = 34
	plan.warn_at = Vector2(40.0, 938.0)
	plan.warn_px = 21
	plan.warn_room = 640.0
	plan.warn_leading = 30.0
	plan.foot_at = Vector2(684.0, 1248.0)
	plan.foot_px = 25
	plan.reach = Vector2(12.0, 26.0)
	return plan


func _init() -> void:
	super(AccountFace.POSE)
	visible = false
	_logout.danger = true
	_save_timer.one_shot = true
	_save_timer.wait_time = SAVE_DELAY
	var ledge := _view.ledge(0)
	for part: Control in [_main, _side]:
		ledge.add_child(part)
	for part: CanvasItem in [_me, _looks, _sample, _notes, _login, _logout, _money, _stats, _back]:
		face.add_child(part)
	add_child(_save_timer)
	# 窓は最後の子へ置く(後から足した子ほど手前に描かれる)。
	add_child(_dialog)


func _ready() -> void:
	EscClose.attach(self, _leave)
	_back.pressed.connect(_leave)
	_stats.pressed.connect(stats_requested.emit)
	_money.resized.connect(_place_stats)
	_main.pressed.connect(_open_dialog.bind(AccountCredentialDialog.Mode.REGISTER))
	for button: BaseButton in [_side, _login]:
		button.pressed.connect(_open_dialog.bind(AccountCredentialDialog.Mode.LOGIN))
	_logout.pressed.connect(_log_out)
	_dialog.submitted.connect(_on_credentials_submitted)
	_save_timer.timeout.connect(_save)
	_me.typed.connect(func(_text: String) -> void: _show_sample())
	_me.committed.connect(_commit_name)
	_looks.icon_picked.connect(_pick_icon)
	_looks.title_picked.connect(_pick_title)
	_looks.mat_picked.connect(_pick_mat)
	_looks.emote_held.connect(
		func(id: String) -> void: _sample.say(EmoteLibrary.get_emote_text(id))
	)
	_looks.emotes_changed.connect(_save_emotes)
	apply_orientation(ScreenOrientation.is_portrait())


## 画面を開くたびに `Main` が呼ぶ。手元の値をすぐ出し、サインインが済んだら読み直す。
func open() -> void:
	_save_failed = false
	_load_from_account()
	_set_busy(true)
	_online = await NetSession.sign_in()
	_set_busy(false)
	_load_from_account()


## 保存済みの値を画面へ読み込む(開いたとき・ログインやログアウトでアカウントが変わったとき)。
func _load_from_account() -> void:
	_icon = AccountService.icon_id()
	_title = AccountService.title_id()
	_mat = AccountService.playmat_id()
	_me.show_profile(AccountService.display_name(), _icon, _title)
	_looks.reload(_icon, _title, _mat)
	_show_sample()
	_refresh_account()


func _compose() -> void:
	if not is_node_ready():
		return
	_plan = _portrait_plan() if portrait else Plan.new()
	_back.place(_plan.back_at, _plan.back_px)
	_money.place(_plan.money_at, _plan.money_px.x, _plan.money_px.y)
	_place_stats()
	_me.compose(portrait)
	_looks.compose(portrait)
	_sample.compose(portrait)
	_place_slab(_main, _plan.main, _plan.main_px)
	_place_slab(_side, _plan.side, _plan.side_px)
	_main.note_below = portrait
	_main.note_font = _plan.note_px
	var right := HORIZONTAL_ALIGNMENT_RIGHT
	_logout.place(_plan.foot_at, _plan.foot_px, right, _plan.reach)
	var left := Vector2(_plan.member_at.x, _plan.foot_at.y)
	_login.place(left, _plan.foot_px, HORIZONTAL_ALIGNMENT_LEFT, _plan.reach)
	_show_sample()
	_refresh_account()


func _place_stats() -> void:
	var at := Vector2(_money.position.x - _plan.stats_gap, _plan.stats_foot)
	_stats.place(at, _plan.stats_px, HORIZONTAL_ALIGNMENT_RIGHT, _plan.reach)


static func _place_slab(slab: SandSlab, area: Rect2, px: int) -> void:
	slab.position = area.position
	slab.custom_minimum_size = area.size
	slab.size = area.size
	slab.font_size = px


func _refresh_account() -> void:
	_money.set_amount(AccountService.currency(), false)
	var member := _is_member()
	_main.visible = not member
	_side.visible = not member and not portrait
	_login.visible = not member and portrait
	_logout.visible = member
	for button: BaseButton in [_main, _side, _login]:
		button.disabled = _busy or not _online
	_logout.disabled = _busy
	_main.note = REGISTER_NOTE if _online else OFFLINE
	_main.note_is_reason = not _online
	_main.queue_redraw()
	_side.queue_redraw()
	_login.queue_redraw()
	_logout.queue_redraw()
	_notes.repaint()
	profile_changed.emit()


func _is_member() -> bool:
	return NetSession.auth != null and NetSession.auth.is_registered()


func _show_sample() -> void:
	_sample.show_profile(_me.name_text, _icon, _title, _mat)


## 板のある所の字と、アカウントについて知っておくこと1つ。保存できなかったときは、そのことを先に言う。
func _paint_notes(shape: PaintedShape) -> void:
	var palette := SandPalette.today()
	var member := _is_member()
	if member:
		var words := MEMBER % NetSession.auth.login_id
		SandText.line(shape, words, _plan.member_at, _plan.member_px, palette.text)
	var note := MEMBER_NOTE if member else GUEST_WARNING
	if _save_failed:
		note = NOT_SAVED
	var ink := palette.ink_soft if member and not _save_failed else SandPalette.danger_ink
	var at := _plan.warn_at
	for part in note.split("\n"):
		for row in SandText.paragraph(part, _plan.warn_px, _plan.warn_room):
			SandText.line(shape, row, at, _plan.warn_px, ink)
			at.y += _plan.warn_leading


# ---------------------------------------------------------------- 見た目の選択と保存


func _pick_icon(id: String) -> void:
	_icon = id
	_me.turn_to(id)
	_on_looks_changed()


func _pick_title(id: String) -> void:
	_title = id
	_me.show_title(id)
	_on_looks_changed()


func _pick_mat(id: String) -> void:
	_mat = id
	_on_looks_changed()


func _on_looks_changed() -> void:
	_show_sample()
	_sample.hop()
	_save_timer.start()


func _commit_name() -> void:
	if _me.name_text.strip_edges() != AccountService.display_name():
		_save_timer.stop()
		_save()


## 戻るときは待ちを打ち切ってすぐ保存する(待ちの間に離れても、選んだものを消さない)。
func _leave() -> void:
	if not _save_timer.is_stopped():
		_save_timer.stop()
		_save()
	else:
		_commit_name()
	_dialog.visible = false
	back_pressed.emit()


func _save() -> void:
	if _saving:
		_save_again = true
		return
	_saving = true
	var ok: bool = await AccountService.save_profile(
		NetSession.client, _uid(), _me.name_text, _icon, _title, _mat
	)
	_saving = false
	_show_saved(ok)
	profile_changed.emit()
	if _save_again:
		_save_again = false
		_save()


func _save_emotes(slots: Array[String]) -> void:
	_show_saved(await AccountService.save_emote_slots(NetSession.client, _uid(), slots))


func _show_saved(ok: bool) -> void:
	_save_failed = not ok
	_notes.repaint()


static func _uid() -> String:
	return NetSession.auth.uid if NetSession.auth != null else ""


# ---------------------------------------------------------------- アカウント


func _open_dialog(mode: AccountCredentialDialog.Mode) -> void:
	if not _busy:
		_dialog.open(mode, -1 if _is_member() else AccountService.currency())


func _on_credentials_submitted(
	mode: AccountCredentialDialog.Mode, login_id: String, password: String
) -> void:
	_set_busy(true)
	var error: String
	if mode == AccountCredentialDialog.Mode.REGISTER:
		error = await NetSession.register(login_id, password)
	else:
		error = await NetSession.log_in(login_id, password)
	_set_busy(false)
	_dialog.finish(error)
	if error.is_empty():
		_load_from_account()


func _log_out() -> void:
	if _busy:
		return
	_set_busy(true)
	await NetSession.log_out()
	_set_busy(false)
	_load_from_account()


func _set_busy(value: bool) -> void:
	_busy = value
	_refresh_account()
