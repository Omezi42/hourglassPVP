class_name CardShopScreen
extends SandScreen
## ショップ(GameDesign.md 21章 / Architecture.md 10.8節)。砂金を使う唯一の場所。
## 空に選んだ品、板に買う操作、砂に品の中身や並びを置く。

signal back_pressed
## パックを開け終えて、デッキへ入れに行く。
signal decks_requested
## 買ったものはアカウント画面・ホームの残高に効くため、購入のたびに通知する。
signal purchased

const TITLE := "ショップ"
## 並びは対局への効き目が大きい順。
const KINDS: Array[ShopCatalog.Kind] = [
	ShopCatalog.Kind.PACK,
	ShopCatalog.Kind.PLAYMAT,
	ShopCatalog.Kind.EMOTE,
	ShopCatalog.Kind.ICON,
]
const PACK_POSE := "shop"
const GOODS_POSE := "shelf"
const DUST := "砂粒"
const FREE := "無料で開ける"
const FREE_NOTE := "今日のぶん 1パック"
const PACKS := "%dパック"
const PRICE := "%s%s"
const SHORT := "あと%s足りません"
const BUY := "購入する"
const OWNED := "アカウント画面で設定できます"
const OPENING := "開けています…"
const BUYING := "購入しています…"
const OFFLINE_PACK := "接続できないため開けられません"
const OFFLINE_BUY := "接続できないため購入できません"

const BACK_AT := Vector2(56.0, 60.0)
const BACK_PX := 34
const PORTRAIT_BACK_AT := Vector2(30.0, 80.0)
const PORTRAIT_BACK_PX := 44
## 品種の字(左端・行の中央の高さ・使える幅)。
const KINDS_AT := Vector3(258.0, 50.0, 620.0)
const KINDS_PX := 18
const KINDS_UNIT := 1.4
const PORTRAIT_KINDS_AT := Vector3(36.0, 137.0, 660.0)
const PORTRAIT_KINDS_PX := 26
const PORTRAIT_KINDS_UNIT := 1.75
const MONEY_AT := Vector2(1224.0, 48.0)
const MONEY_PX := Vector2i(24, 15)
const PORTRAIT_MONEY_AT := Vector2(688.0, 64.0)
const PORTRAIT_MONEY_PX := Vector2i(32, 21)
const MONEY_GAP := 30.0
## 弾の字(縦だけ。横は右に立つ器を押す)。選んでいる弾の名前を兼ねる。
const PORTRAIT_PACKS_AT := Vector3(396.0, 262.0, 316.0)
const PORTRAIT_PACKS_PX := 32

const MAIN := Rect2(44.0, 456.0, 760.0, 96.0)
const SIDES: Array[Rect2] = [Rect2(818.0, 456.0, 196.0, 96.0), Rect2(1028.0, 456.0, 212.0, 96.0)]
const PORTRAIT_MAIN := Rect2(24.0, 690.0, 672.0, 124.0)
const PORTRAIT_SIDES: Array[Rect2] = [
	Rect2(24.0, 840.0, 326.0, 96.0), Rect2(370.0, 840.0, 326.0, 96.0)
]
const MAIN_PX := 52
const NOTE_PX := 17
const OWNED_PX := 26
const PORTRAIT_MAIN_PX := 58
const PORTRAIT_NOTE_PX := 22
const PORTRAIT_OWNED_PX := 32
const SIDE_PX := 21
const SIDE_NOTE_PX := 15
const PORTRAIT_SIDE_PX := 27
const PORTRAIT_SIDE_NOTE_PX := 21

const MESSAGE_AT := Vector2(442.0, 428.0)
const MESSAGE_PX := 17
const PORTRAIT_MESSAGE_AT := Vector2(396.0, 660.0)
const PORTRAIT_MESSAGE_PX := 22
const GOLD_GRAINS := 90
const GOLD_SECONDS := 0.6

var _kind := ShopCatalog.Kind.PACK
var _pack := 0
var _id := ""
var _packs: Array[PackDefinition] = []
var _busy := false
var _words := ""
## 開いた直後の残高は、増えたわけではないので数え上げない。
var _balance_seen := false
var _back := SandWord.make_back(TITLE)
var _gold := SandMoney.new()
var _dust := SandMoney.new()
var _choice: SandChoice
var _pack_choice: SandChoice
var _main := SandSlab.make("", MAIN.size, MAIN_PX, SandSlab.Kind.MAIN)
var _sides: Array[SandSlab] = []
var _stage := ShopPackStage.new()
var _exhibit := ShopExhibit.new()
var _facts := ShopPackFacts.new()
var _item_facts := ShopItemFacts.new()
var _lineup := ShopLineup.new()
var _shelf := ShopShelf.new()
var _message := Control.new()
var _preview := ShopSetPreview.new()
var _dig := PackDig.new()
var _grains := SandGrains.new()
## 棚の側の物(開封のあいだは引っ込める)。
var _counter := Control.new()
var _swap: Tween


func _init() -> void:
	super(PACK_POSE)
	_dust.unit = DUST
	_gold.resized.connect(_place_dust)
	_message.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_message.draw.connect(_draw_message)
	for i in 2:
		_sides.append(SandSlab.make("", SIDES[i].size, SIDE_PX, SandSlab.Kind.SIDE))
	_counter.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for part: Control in [_exhibit, _main, _sides[0], _sides[1], _stage]:
		_counter.add_child(part)
	_view.ledge(0).add_child(_counter)
	_view.ledge(0).add_child(_dig.behind)
	middle.add_child(_dig.sky)
	_dig.light = _view.light
	for part: Control in [_facts, _item_facts, _lineup, _shelf, _message, _gold, _dust, _back]:
		face.add_child(part)


func _ready() -> void:
	EscClose.attach(self, back_pressed.emit)
	_back.pressed.connect(back_pressed.emit)
	_main.pressed.connect(_on_main)
	_main.felt.connect(func() -> void: _stage.position.y = _main.lift())
	for i in 2:
		_sides[i].pressed.connect(_on_side.bind(i))
	_stage.picked.connect(_pick_pack)
	_lineup.pressed.connect(func() -> void: _preview.open_pack(_packs[_pack].id))
	_shelf.picked.connect(_pick_item)
	_dig.closed.connect(_leave_dig)
	_dig.decks_requested.connect(decks_requested.emit)
	add_child(_grains)
	add_child(_preview)
	add_child(_dig)
	apply_orientation(ScreenOrientation.is_portrait())


## 画面を開くたびに `Main` が呼ぶ。残高は購入で必ず動くため、開くたびに読み直す。
## `focus_set_id` を渡すと、そのテーマを含む弾を選んで開く(デッキ編集の錠前からの導線)。
func open(focus_set_id := "") -> void:
	_words = ""
	_packs.clear()
	for id in ShopCatalog.pack_ids():
		_packs.append(PackDefinition.load_pack(id))
	var focus := ShopCatalog.pack_of_set(focus_set_id) if not focus_set_id.is_empty() else ""
	_pack = 0
	for i in _packs.size():
		if _packs[i].id == focus:
			_pack = i
	_kind = _kinds()[0]
	_adopt_pose(false)
	_compose()


## 売り物のある品種。
func _kinds() -> Array[ShopCatalog.Kind]:
	return KINDS.filter(func(kind: ShopCatalog.Kind) -> bool: return not _ids(kind).is_empty())


static func _ids(kind: ShopCatalog.Kind) -> Array:
	return (
		ShopCatalog
		. items()
		. filter(func(item: Dictionary) -> bool: return item["kind"] == kind)
		. map(func(item: Dictionary) -> String: return item["id"])
	)


## 縦では、品の並びの砂をパックより高くする(段に並べるため)。
func _adopt_pose(moving: bool) -> void:
	var before := _pose_name
	_pose_name = PACK_POSE if _kind == ShopCatalog.Kind.PACK else GOODS_POSE
	if moving and before != _pose_name and SandLand.here() == before:
		SandLand.travel(_pose_name, 0)


func _compose() -> void:
	if not is_node_ready() or _packs.is_empty():
		return
	_back.place(
		PORTRAIT_BACK_AT if portrait else BACK_AT, PORTRAIT_BACK_PX if portrait else BACK_PX
	)
	var money_px := PORTRAIT_MONEY_PX if portrait else MONEY_PX
	_gold.place(PORTRAIT_MONEY_AT if portrait else MONEY_AT, money_px.x, money_px.y)
	_place_dust()
	_place_choices()
	_stage.show_packs(_packs, _pack, portrait)
	_show_kind(false)
	_refresh()
	if _dig.visible:
		_dig.arrange(portrait)


func _place_dust() -> void:
	var px := PORTRAIT_MONEY_PX if portrait else MONEY_PX
	var right := _gold.position + Vector2(-MONEY_GAP, _gold.size.y * 0.5)
	_dust.place(right, px.x, px.y)


func _place_choices() -> void:
	if _choice != null:
		_choice.queue_free()
	if _pack_choice != null:
		_pack_choice.queue_free()
		_pack_choice = null
	var kinds := _kinds()
	var names := kinds.map(ShopCatalog.kind_name)
	var at := PORTRAIT_KINDS_AT if portrait else KINDS_AT
	var px := PORTRAIT_KINDS_PX if portrait else KINDS_PX
	var unit := PORTRAIT_KINDS_UNIT if portrait else KINDS_UNIT
	_choice = SandChoice.new(names, kinds.find(_kind), px, at.z, unit)
	_choice.position = Vector2(at.x, at.y - SandChoice.row() * 0.5)
	_choice.picked.connect(func(index: int) -> void: _pick_kind(kinds[index]))
	face.add_child(_choice)
	if not portrait:
		return
	var packs := _packs.map(func(pack: PackDefinition) -> String: return pack.display_name)
	at = PORTRAIT_PACKS_AT
	_pack_choice = SandChoice.new(packs, _pack, PORTRAIT_PACKS_PX, at.z)
	_pack_choice.position = Vector2(at.x, at.y - SandChoice.row() * 0.5)
	_pack_choice.picked.connect(_pick_pack)
	face.add_child(_pack_choice)


## 品種に合わせて、出すものを入れ替える。
func _show_kind(moving: bool) -> void:
	var pack := _kind == ShopCatalog.Kind.PACK
	for part: Control in [_stage, _facts, _lineup]:
		part.visible = pack
	for part: Control in [_exhibit, _item_facts, _shelf]:
		part.visible = not pack
	if _pack_choice != null:
		_pack_choice.visible = pack
	if pack:
		_lineup.show_pack(_packs[_pack], portrait, moving)
		return
	var ids := _ids(_kind)
	if not ids.has(_id):
		_id = ids[0]
	_shelf.show_goods(_kind, ids, _id, portrait)


## 残高・所持・板の文言を読み直す。
func _refresh() -> void:
	_gold.set_amount(AccountService.currency(), _balance_seen)
	_dust.set_amount(AccountService.sand_dust(), _balance_seen)
	_balance_seen = true
	if _kind == ShopCatalog.Kind.PACK:
		_facts.show_pack(_packs[_pack], portrait)
		_dress_pack()
	else:
		_item_facts.show_item(_kind, _id, portrait)
		_exhibit.show_item(_kind, _id, portrait)
		_shelf.refresh()
		_dress_item()
	_message.queue_redraw()


## 無料が残っていれば主の板が「無料で開ける」、無ければ「1パック」が主の板になる。
func _dress_pack() -> void:
	var free := AccountService.free_pack_available()
	_place_main(PORTRAIT_MAIN if portrait else MAIN)
	if free:
		_say_on(_main, FREE, FREE_NOTE, true)
	else:
		_say_price(_main, 1)
	_main.font_size = PORTRAIT_MAIN_PX if portrait else MAIN_PX
	var spots := PORTRAIT_SIDES if portrait else SIDES
	for i in 2:
		var slab := _sides[i]
		slab.visible = free or i == 0
		slab.position = spots[i].position
		slab.custom_minimum_size = Vector2.ZERO
		slab.size = spots[i].size
		slab.font_size = PORTRAIT_SIDE_PX if portrait else SIDE_PX
		slab.note_font = PORTRAIT_SIDE_NOTE_PX if portrait else SIDE_NOTE_PX
	if free:
		_say_price(_sides[0], 1)
		_say_price(_sides[1], PackService.BULK_COUNT)
	else:
		_sides[0].size.x = spots[1].end.x - spots[0].position.x
		_say_price(_sides[0], PackService.BULK_COUNT)


func _place_main(area: Rect2) -> void:
	_main.position = area.position
	_main.custom_minimum_size = area.size
	_main.size = area.size
	_main.note_below = portrait
	_main.note_font = PORTRAIT_NOTE_PX if portrait else NOTE_PX


func _say_price(slab: SandSlab, count: int) -> void:
	var cost := _packs[_pack].price * count
	var lack := cost - AccountService.currency()
	var note := PRICE % [CurrencyRules.amount_text(cost), CurrencyRules.CURRENCY_NAME]
	if lack > 0:
		note = SHORT % CurrencyRules.amount_text(lack)
	_say_on(slab, PACKS % count, note, lack <= 0)


func _say_on(slab: SandSlab, label: String, note: String, enabled: bool) -> void:
	slab.label = label
	slab.note = note
	slab.disabled = _busy or not enabled
	slab.note_is_reason = not enabled or _busy
	slab.mouse_default_cursor_shape = CURSOR_ARROW if slab.disabled else CURSOR_POINTING_HAND
	slab.queue_redraw()


func _dress_item() -> void:
	for slab in _sides:
		slab.visible = false
	_place_main(PORTRAIT_MAIN if portrait else MAIN)
	if AccountService.owns(_kind, _id):
		_main.font_size = PORTRAIT_OWNED_PX if portrait else OWNED_PX
		_say_on(_main, OWNED, "", false)
		return
	_main.font_size = PORTRAIT_MAIN_PX if portrait else MAIN_PX
	var enough := AccountService.currency() >= ShopCatalog.price(_kind, _id)
	_say_on(_main, BUY, "", enough)


func _pick_kind(kind: ShopCatalog.Kind) -> void:
	if kind == _kind:
		return
	_kind = kind
	_words = ""
	_adopt_pose(true)
	_show_kind(true)
	_refresh()


func _pick_pack(index: int) -> void:
	if index == _pack or _busy:
		return
	_pack = index
	_words = ""
	if _pack_choice != null:
		_pack_choice.chosen = index
	SoundBank.play(SoundBank.Sfx.PACK_PICK)
	_stage.choose(index)
	_lineup.show_pack(_packs[index], portrait, true)
	_refresh()


func _pick_item(id: String) -> void:
	if id == _id or _busy:
		return
	_id = id
	_words = ""
	_shelf.choose(id)
	_refresh()
	_exhibit.hop()


func _on_main() -> void:
	if _kind != ShopCatalog.Kind.PACK:
		_buy()
	else:
		_open_packs(1, AccountService.free_pack_available())


func _on_side(index: int) -> void:
	var bulk := index == 1 or not _sides[1].visible
	_open_packs(PackService.BULK_COUNT if bulk else 1, false)


## 品を選ぶ → 「購入する」の2段階を確認とし、窓は出さない(GameDesign.md 21章)。
func _buy() -> void:
	if _busy or AccountService.owns(_kind, _id):
		return
	_wait(BUYING)
	var kind := _kind
	var id := _id
	var result := {"ok": false, "message": OFFLINE_BUY}
	if await NetSession.sign_in():
		var uid := NetSession.auth.uid if NetSession.auth != null else ""
		result = await AccountService.purchase(NetSession.client, uid, kind, id)
	_busy = false
	_words = "" if bool(result["ok"]) else str(result["message"])
	_refresh()
	if bool(result["ok"]):
		purchased.emit()
		_pour_gold()


## 払った砂金が残高から品へ流れ込み、届いたところで品が跳ねる。
func _pour_gold() -> void:
	var palette := SandPalette.today()
	var from := _gold.position + _gold.size * 0.5
	var spray := SandGrains.spray(
		GOLD_GRAINS, [palette.accent, palette.sand_hi], _gold.size * 0.4, Vector2.ZERO
	)
	spray.life = GOLD_SECONDS
	SoundBank.play(SoundBank.Sfx.GOLD)
	_grains.stream(from, _exhibit.heart(), Vector2(30.0, 20.0), 0.0, GOLD_SECONDS * 0.5, spray)
	await get_tree().create_timer(GOLD_SECONDS).timeout
	SoundBank.play(SoundBank.Sfx.GOODS)
	_exhibit.hop()


## パックを開ける。抽選と保存を済ませてから、開封の画面で結果を見せる。
func _open_packs(count: int, free: bool) -> void:
	if _busy:
		return
	var pack := _packs[_pack]
	_wait(OPENING)
	var before := {}
	for id in ShopCatalog.pack_card_ids(pack):
		before[id] = AccountService.card_count(id)
	var dust := AccountService.sand_dust()
	var result := {"ok": false, "message": OFFLINE_PACK}
	if await NetSession.sign_in():
		var uid := NetSession.auth.uid if NetSession.auth != null else ""
		var random := RandomNumberGenerator.new()
		random.randomize()
		result = await PackService.open_packs(NetSession.client, uid, pack.id, count, free, random)
	_busy = false
	_words = "" if bool(result["ok"]) else str(result["message"])
	_refresh()
	if bool(result["ok"]):
		_enter_dig(pack, result["packs"], before, dust)
		purchased.emit()


## 棚が引っ込み、地形が開封の姿へ動く。
func _enter_dig(pack: PackDefinition, packs: Array, before: Dictionary, dust: int) -> void:
	_pose_name = PackDig.POSE
	SandLand.travel(_pose_name, 0)
	_swap_counter(0.0)
	_dig.begin(pack, packs, before, dust)


func _leave_dig() -> void:
	_dig.put_away()
	_pose_name = PACK_POSE
	SandLand.travel(_pose_name, 0)
	_compose()
	_swap_counter(1.0)


func _swap_counter(alpha: float) -> void:
	if _swap != null and _swap.is_valid():
		_swap.kill()
	var parts: Array[Control] = [_counter, face]
	for part in parts:
		part.visible = true
		part.mouse_behavior_recursive = (
			Control.MOUSE_BEHAVIOR_INHERITED if alpha > 0.0 else Control.MOUSE_BEHAVIOR_DISABLED
		)
	_swap = create_tween().set_parallel(true)
	for part in parts:
		_swap.tween_property(part, "modulate:a", alpha, LEAVE_SECONDS)
	if alpha <= 0.0:
		_swap.chain().tween_callback(
			func() -> void:
				for part in parts:
					part.visible = false
		)


func _wait(words: String) -> void:
	_busy = true
	_words = words
	_refresh()


func _draw_message() -> void:
	if _words.is_empty():
		return
	var at := PORTRAIT_MESSAGE_AT if portrait else MESSAGE_AT
	var px := PORTRAIT_MESSAGE_PX if portrait else MESSAGE_PX
	SandText.line(_message, _words, at, px, SandPalette.today().text)
