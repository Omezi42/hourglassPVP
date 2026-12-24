extends SceneTree
## アカウント画面の合格基準(機械で測れるもの。`SandAudit`)を縦横で確かめる。
## あわせて、選んだものがその場で見本へ出る・エモートが2つ押すと入れ替わる・ゲストと登録済みで板が替わることを見る。
## 引数 `-- landscape` / `-- portrait` で向きを絞る(省略で両方)。通信はしない(`open()` を呼ばない)。

const LONG_NAME := "あいうえおかきくけこ"
const LONG_ID := "abcdefghijklmnopqrst"
const SETTLE_SECONDS := 0.3

## `SandAudit` より先に部品を読む(`SandAudit` から読み始めると、終了のときに Godot が落ちる)。
var _parts := SandWord
var _audit: SandAudit
var _stage: SubViewport
var _side := ""
var _portrait := false
var _expected := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	_audit = SandAudit.new()
	_stage = SubViewport.new()
	root.add_child(_stage)
	var args := OS.get_cmdline_user_args()
	for portrait: bool in [false, true]:
		if args.has("portrait" if not portrait else "landscape"):
			continue
		_portrait = portrait
		_side = "portrait" if portrait else "landscape"
		ScreenOrientation.force_portrait_for_test(portrait)
		_stage.size = ScreenOrientation.base_size()
		await _audit_screen()
	ScreenOrientation.force_portrait_for_test(false)
	_audit.finish()
	if _audit.checked != _expected:
		_audit.problems.append("測った画面が %d/%d しかない" % [_audit.checked, _expected])
	for line in _audit.problems:
		print(line)
	if _audit.problems.is_empty():
		print("account ui audit passed")
	else:
		print("account ui audit FAILED: %d" % _audit.problems.size())
	quit()


func _measure(name: String, screen: Control) -> void:
	await create_timer(SETTLE_SECONDS).timeout
	_expected += 1
	await _audit.check("%s/%s" % [_side, name], screen, _portrait)


func _expect(ok: bool, what: String) -> void:
	if not ok:
		_audit.problems.append("%s: %s" % [_side, what])


## すべての品を持っている人。
func _own_everything() -> void:
	AccountService._profile = {
		"currency": 1234567,
		"display_name": LONG_NAME,
		"owned_icons": UserProfileLibrary.get_available_icon_ids(),
		"owned_playmats": PlaymatLibrary.purchasable_ids(),
		"owned_emotes": EmoteLibrary.EMOTES.keys(),
		"owned_titles": ["proposer", "hakoniwa_ou"],
	}


func _audit_screen() -> void:
	AccountService.reset()
	var screen := AccountScreen.new()
	_stage.add_child(screen)
	SoundBank.wire_tree(screen)
	screen.visible = true
	screen.settle()
	screen._load_from_account()
	await _measure("はじめて開いた", screen)
	_own_everything()
	screen._load_from_account()
	for tab: int in AccountLooks.Tab.values():
		screen._looks.show_tab(tab)
		await _measure(AccountLooks.TABS[tab], screen)
	await _audit_picks(screen)
	screen._online = false
	screen._show_saved(false)
	screen._refresh_account()
	_expect(screen._main.disabled, "接続できないのに登録の板を押せる")
	await _measure("接続できない", screen)
	NetSession.auth = FirebaseAuth.new(null)
	NetSession.auth.login_id = LONG_ID
	screen._online = true
	screen._show_saved(true)
	screen._load_from_account()
	_expect(not screen._main.visible and screen._logout.visible, "登録済みなのに登録の板が残る")
	await _measure("登録済み", screen)
	NetSession.auth.free()
	NetSession.auth = null
	screen.queue_free()
	await process_frame


func _audit_picks(screen: AccountScreen) -> void:
	var looks := screen._looks
	looks.show_tab(AccountLooks.Tab.ICON)
	looks._pieces[3].pressed.emit()
	_expect(screen._sample._tag._band.icon_id == looks._pieces[3].id, "選んだアイコンが見本に出ない")
	_expect(not screen._save_timer.is_stopped(), "選んだのに保存されない")
	screen._save_timer.stop()
	looks.show_tab(AccountLooks.Tab.EMOTE)
	var spare := looks._pieces[EmoteLibrary.SLOT_COUNT].id
	var used := looks._pieces[1].id
	looks._pieces[1].pressed.emit()
	looks._pieces[EmoteLibrary.SLOT_COUNT].pressed.emit()
	_expect(
		looks._emotes[1] == spare and looks._emotes.find(used) >= EmoteLibrary.SLOT_COUNT, "入れ替わらない"
	)
	_expect(AccountService.emote_slots()[1] == spare, "入れ替えた4つが保存されない")
	await _measure("エモートを入れ替えた", screen)
