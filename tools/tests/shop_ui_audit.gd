extends SceneTree
## ショップと開封の合格基準(機械で測れるもの。`SandAudit`)を縦横で確かめる。
## あわせて、板の文言と押せるかどうか・弾と品の選び替え・開封を最後まで進められること・開封の節目の音の順番を見る。
## 引数 `-- landscape` / `-- portrait` で向きを絞る(省略で両方)。

const SETTLE_SECONDS := 0.5
## 開封の1場面を待つ上限。
const LIMIT_MSEC := 9000
const PACK := "first"
const GOLD := 1250
const DUST := 340
## `_audit_dig()` の1パック目(レジェンド → 払ったレア → 残り全部)で、この順に鳴る音。
const DIG_SOUNDS: Array[SoundBank.Sfx] = [
	SoundBank.Sfx.STAND,
	SoundBank.Sfx.PACK_FALL,
	SoundBank.Sfx.PACK_OPEN,
	SoundBank.Sfx.TIME_STOP,
	SoundBank.Sfx.LEGEND_RISE,
	SoundBank.Sfx.LEGEND,
	SoundBank.Sfx.CARD_STAND,
	SoundBank.Sfx.DIG_BRUSH,
	SoundBank.Sfx.CARD_DIG,
	SoundBank.Sfx.CARD_SPARK,
	SoundBank.Sfx.PILE_SWELL,
	SoundBank.Sfx.CARD_DUST,
]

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
		print("shop ui audit passed")
	else:
		print("shop ui audit FAILED: %d" % _audit.problems.size())
	quit()


static func _seed(gold: int, free: bool) -> void:
	AccountService._profile = {
		"currency": gold,
		"sand_dust": DUST,
		"display_name": "いちばん長い名前の人",
		"free_pack_date": "" if free else DailyMissionService.today(),
	}


func _measure(name: String, screen: CardShopScreen) -> void:
	await create_timer(SETTLE_SECONDS).timeout
	_expected += 1
	await _audit.check("%s/%s" % [_side, name], screen, _portrait)


func _expect(ok: bool, what: String) -> void:
	if not ok:
		_audit.problems.append("%s: %s" % [_side, what])


func _audit_screen() -> void:
	_seed(GOLD, true)
	var screen := CardShopScreen.new()
	_stage.add_child(screen)
	SoundBank.wire_tree(screen)
	screen.settle()
	screen.open()
	await _measure("無料あり", screen)
	_expect(screen._main.label == CardShopScreen.FREE, "無料が残っているのに板が無料でない")
	_seed(GOLD, false)
	screen.open()
	await _measure("無料なし", screen)
	_expect(screen._main.label == CardShopScreen.PACKS % 1, "無料が無いのに板が1パックでない")
	_expect(screen._sides[0].visible and not screen._sides[1].visible, "小さい板が1枚でない")
	_seed(0, false)
	screen.open()
	await _measure("砂金なし", screen)
	_expect(screen._main.disabled and screen._sides[0].disabled, "買えないのに押せる")
	_seed(GOLD, true)
	for i in screen._packs.size():
		screen._pick_pack(i)
		await _measure("弾%d" % (i + 1), screen)
	for kind in screen._kinds():
		if kind == ShopCatalog.Kind.PACK:
			continue
		screen._pick_kind(kind)
		await _measure(ShopCatalog.kind_name(kind), screen)
		var last: String = CardShopScreen._ids(kind).back()
		screen._pick_item(last)
		await _measure(ShopCatalog.kind_name(kind) + "の最後", screen)
		_expect(screen._item_facts._id == last, "押した品に替わらない")
	screen.open("still_time")
	_expect(screen._packs[screen._pack].id == PACK, "テーマから弾へ引けない")
	await _audit_dig(screen)
	screen.queue_free()
	await process_frame


## 全レアリティを含む2パックを、最後まで掘り出す。
func _audit_dig(screen: CardShopScreen) -> void:
	var cards: Array[String] = []
	for rarity in [
		CardEnums.Rarity.LEGENDARY,
		CardEnums.Rarity.EPIC,
		CardEnums.Rarity.RARE,
		CardEnums.Rarity.COMMON,
		CardEnums.Rarity.COMMON
	]:
		cards.append(_any_of(rarity))
	var entry := {"cards": cards, "overflow": [false, false, false, false, true]}
	var pack := PackDefinition.load_pack(PACK)
	SoundBank.play_log.clear()
	screen._enter_dig(pack, [entry, entry], {}, DUST)
	var dig := screen._dig
	await _until(func() -> bool: return dig._step == PackDig.Step.SEALED, "封をした器が立たない")
	await _measure("封をした器", screen)
	_turn(dig, PI * 0.35)
	await _until(func() -> bool: return dig._swing.is_still(), "手前で離した器が止まらない")
	_expect(dig._step == PackDig.Step.SEALED, "横倒しの手前で離しても、封が切れてしまう")
	_turn(dig, PI * 0.7)
	await _until(func() -> bool: return dig._step == PackDig.Step.DIG, "山にならない")
	await _measure("5つの山", screen)
	dig._piles[0].pressed.emit()
	await _until(
		func() -> bool: return dig._legend.mouse_filter == Control.MOUSE_FILTER_STOP, "レジェンドが立たない"
	)
	await _measure("レジェンド", screen)
	_tap(dig._legend)
	await _until(func() -> bool: return dig._step == PackDig.Step.DIG, "列へ戻らない")
	_sweep(dig, dig._piles[2], 0.3)
	var half_way := dig._piles[2].cleared
	_expect(half_way > 0.0 and not dig._piles[2].taken, "途中まで払った山が、そのまま残らない")
	_sweep(dig, dig._piles[2], 1.0)
	_expect(dig._piles[2].taken and dig._step == PackDig.Step.DIG, "払いきっても掘り出せない")
	_expect(not dig._piles[1].taken and not dig._piles[3].taken, "払っていない山まで掘り出した")
	dig._dig_all.pressed.emit()
	await _until(func() -> bool: return dig._step == PackDig.Step.DONE, "掘り終わらない")
	await _measure("掘り終わり", screen)
	var gain := RarityTable.get_table().gain_of(CardEnums.Rarity.COMMON)
	_expect(dig._dust == DUST + gain, "上限を超えたぶんの砂粒が残高へ入らない")
	_expect_sounds(DIG_SOUNDS)
	dig._slab.pressed.emit()
	await _until(func() -> bool: return dig._step == PackDig.Step.SEALED, "つぎのパックが立たない")
	_expect(dig._index == 1, "つぎのパックへ進まない")
	_tap(dig)
	_release(dig)
	_expect(dig._step == PackDig.Step.TURNING, "押しただけでは返らない")
	await _until(func() -> bool: return dig._step == PackDig.Step.DIG, "押して返した器が山にならない")
	dig._close_word.pressed.emit()
	await _measure("ショップへ戻った", screen)
	_expect(not dig.visible and screen._main.is_visible_in_tree(), "閉じても棚へ戻らない")


func _expect_sounds(expected: Array[SoundBank.Sfx]) -> void:
	if SoundBank.is_muted():
		return
	var from := 0
	for sfx in expected:
		from = SoundBank.play_log.find(sfx, from) + 1
		_expect(from > 0, "開封の節目の音が、順番どおりに鳴らない: %s" % SoundBank.Sfx.find_key(sfx))
		if from == 0:
			return


static func _any_of(rarity: CardEnums.Rarity) -> String:
	for id in ShopCatalog.pack_card_ids(PackDefinition.load_pack(PACK)):
		if CardLibrary.find_by_id(id).rarity == rarity:
			return id
	return ""


static func _tap(where: Control) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = true
	where.gui_input.emit(event)


static func _release(where: Control) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	where.gui_input.emit(event)


## 封をした器の首の真上をつかんで、`angle` まで回した所で離す。
static func _turn(dig: PackDig, angle: float) -> void:
	var neck := dig._vessel.position + dig._vessel.neck()
	var button := InputEventMouseButton.new()
	button.button_index = MOUSE_BUTTON_LEFT
	button.position = neck - Vector2(0.0, dig._plan.tall * 0.27)
	button.pressed = true
	dig.gui_input.emit(button)
	dig._swing.dragged = true
	dig._swing.angle = angle
	var release := button.duplicate() as InputEventMouseButton
	release.pressed = false
	dig.gui_input.emit(release)


## 山の左の端から、山の幅の `share` だけ横へ払って離す。
static func _sweep(dig: PackDig, pile: DigPile, share: float) -> void:
	var from := pile.foot() - Vector2(pile.half(), 20.0)
	for pressed: bool in [true, false]:
		var button := InputEventMouseButton.new()
		button.button_index = MOUSE_BUTTON_LEFT
		button.pressed = pressed
		button.position = from
		if not pressed:
			var motion := InputEventMouseMotion.new()
			motion.position = from + Vector2(pile.half() * 2.0 * share, 0.0)
			dig._feel(motion, Transform2D.IDENTITY)
		dig._feel(button, Transform2D.IDENTITY)


func _until(done: Callable, what: String) -> void:
	var limit := Time.get_ticks_msec() + LIMIT_MSEC
	while not done.call():
		if Time.get_ticks_msec() > limit:
			_expect(false, what)
			return
		await process_frame
