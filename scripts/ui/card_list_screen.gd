class_name CardListScreen
extends SandScreen
## 砂時計図鑑(GameDesign.md 9章 / Architecture.md 10.27節)。砂丘に全カードが立ち、左(縦では上)の空に、
## 選んだ1枚が日を背に大きく立つ。

signal back_pressed
## ショップへ。`set_id` が空でなければ、そのテーマの弾を開く。
signal shop_requested(set_id: String)

## 並び順。`ORDERS` と同じ並び。
enum Order { COST, POOL, THEME }

const TITLE := "砂時計図鑑"
const ORDERS: Array[String] = ["コスト順", "追加順", "テーマ順"]
const COLLECTED := "収集 %d / %d種"
const CRAFT := "生成する"
const DEMO := "実演を見る"
const SHOP := "ショップへ"

const BACK_AT := Vector2(56.0, 60.0)
const BACK_PX := 34
const PORTRAIT_BACK_AT := Vector2(30.0, 80.0)
const PORTRAIT_BACK_PX := 44
const COUNT_AT := Vector2(1228.0, 56.0)
const COUNT_PX := 17
const PORTRAIT_COUNT_AT := Vector2(692.0, 76.0)
const PORTRAIT_COUNT_PX := 24
## 「ショップへ」と、その右の収集数のあいだ。
const SHOP_GAP := 40.0
## 並び順の字の、行の左端と中央の高さ。
const ORDER_AT := Vector2(664.0, 50.0)
const ORDER_PX := 17
const ORDER_ROOM := 340.0
const PORTRAIT_ORDER_AT := Vector2(362.0, 636.0)
const PORTRAIT_ORDER_PX := 24
const PORTRAIT_ORDER_UNIT := 1.4
const GLASS_FOOT := Vector2(180.0, 402.0)
const GLASS_TALL := 280.0
const PORTRAIT_GLASS_FOOT := Vector2(180.0, 506.0)
const PORTRAIT_GLASS_TALL := 340.0
const DEMO_AT := Vector2(56.0, 478.0)
const DEMO_WIDE := 384.0
const PORTRAIT_DUNE := Rect2(6.0, 716.0, 708.0, 564.0)
## 選んだ1枚にできることの字。
const CRAFT_AT := Vector2(440.0, 455.0)
const WORD_PX := 17
const PORTRAIT_DEMO_AT := Vector2(32.0, 645.0)
const PORTRAIT_CRAFT_AT := Vector2(190.0, 645.0)
const PORTRAIT_WORD_PX := 24
const PORTRAIT_REACH := Vector2(12.0, 26.0)
## 器が飛んで立つまで待ってから、実演を始める。
const DEMO_WAIT := 0.5

var _selected: CardData
var _order := Order.COST
var _collected := Vector2i.ZERO
var _glass := AlmanacGlass.new()
var _dune := AlmanacDune.new()
var _card := AlmanacCard.new()
var _demo := DemoFrame.new()
var _back := SandWord.make_back(TITLE)
var _count := Control.new()
var _choice: SandChoice
var _craft_word := SandWord.make(CRAFT, SandWord.On.NIGHT)
var _demo_word := SandWord.make(DEMO, SandWord.On.NIGHT)
var _shop_word := SandWord.make(SHOP, SandWord.On.NIGHT)
var _words := WordWindow.new()
var _demo_window := DemoWindow.new()
var _craft := CraftModal.new()


func _init() -> void:
	super(AlmanacDune.POSE)
	_count.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_count.draw.connect(_draw_count)
	middle.add_child(_glass)
	for part: Control in [_dune, _card, _demo, _count, _craft_word, _demo_word, _shop_word, _back]:
		face.add_child(part)


func _ready() -> void:
	EscClose.attach(self, back_pressed.emit)
	_back.pressed.connect(back_pressed.emit)
	_craft_word.pressed.connect(func() -> void: _craft.open(_selected))
	_demo_word.pressed.connect(func() -> void: _demo_window.open(_selected))
	_shop_word.pressed.connect(func() -> void: shop_requested.emit(""))
	_dune.picked.connect(_pick)
	_card.word_pressed.connect(_words.open)
	_craft.crafted.connect(func(_made: CardData) -> void: refresh_ownership())
	_craft.shop_requested.connect(shop_requested.emit)
	for window: SandWindow in [_words, _demo_window, _craft]:
		add_child(window)
	apply_orientation(ScreenOrientation.is_portrait())


## 画面を開くたびに `Main` が呼ぶ。持っているカードは画面の外(ショップなど)で変わるため、数え直す。
func open() -> void:
	_count_up()
	_dune.show_sections(_sections(), false)
	if _selected == null:
		# 開いた直後に空が空かないよう、持っている先頭の1枚を立てておく。
		_stand(_first_owned())
	else:
		_dress()
		_start_demo()


## 生成した・ショップから戻った。見ていた場所のまま、持っているカードだけを入れ直す。
func refresh_ownership() -> void:
	_count_up()
	_dune.refresh()
	_dress()
	_start_demo()


func _count_up() -> void:
	_collected = AccountService.collected_card_counts()
	_place_shop_word()
	_count.queue_redraw()


## 外から1枚を選んで開く(ホームの「今日のカード」)。
func show_card(card: CardData) -> void:
	_stand(card)
	_dune.reveal(card)


func _compose() -> void:
	if not is_node_ready():
		return
	_back.place(
		PORTRAIT_BACK_AT if portrait else BACK_AT, PORTRAIT_BACK_PX if portrait else BACK_PX
	)
	_place_order()
	_dune.arrange(AlmanacDune.upright(PORTRAIT_DUNE) if portrait else AlmanacDune.Plan.new())
	_card.arrange(portrait)
	if portrait:
		_glass.arrange(PORTRAIT_GLASS_FOOT, PORTRAIT_GLASS_TALL)
	else:
		_glass.arrange(GLASS_FOOT, GLASS_TALL)
	_demo.visible = not portrait
	_demo.position = DEMO_AT
	_demo.fit(DEMO_WIDE)
	_dress()
	_place_shop_word()
	_count.queue_redraw()


func _count_text() -> String:
	return COLLECTED % [_collected.x, _collected.y]


## 収集数のすぐ左。桁が増えても間を保つ。
func _place_shop_word() -> void:
	var at := PORTRAIT_COUNT_AT if portrait else COUNT_AT
	var px := PORTRAIT_COUNT_PX if portrait else COUNT_PX
	at.x -= SandText.width_of(_count_text(), px) + SHOP_GAP
	var reach := PORTRAIT_REACH if portrait else SandWord.REACH
	_shop_word.place(at, px, HORIZONTAL_ALIGNMENT_RIGHT, reach)


func _place_order() -> void:
	if _choice != null:
		_choice.queue_free()
	var px := PORTRAIT_ORDER_PX if portrait else ORDER_PX
	var unit := PORTRAIT_ORDER_UNIT if portrait else 1.0
	_choice = SandChoice.new(ORDERS, _order, px, ORDER_ROOM, unit)
	_choice.position = PORTRAIT_ORDER_AT if portrait else ORDER_AT
	_choice.position.y -= SandChoice.row() * 0.5
	_choice.picked.connect(_on_order_picked)
	face.add_child(_choice)


## 選んだ1枚にできることの字を出し入れする。
func _dress() -> void:
	var can := (
		_selected != null
		and CraftModal.craftable(_selected)
		and AccountService.card_count(_selected.id) < CardOwnership.cap(_selected)
	)
	_craft_word.visible = can
	_demo_word.visible = portrait
	if portrait:
		var left := HORIZONTAL_ALIGNMENT_LEFT
		_demo_word.place(PORTRAIT_DEMO_AT, PORTRAIT_WORD_PX, left, PORTRAIT_REACH)
		_craft_word.place(PORTRAIT_CRAFT_AT, PORTRAIT_WORD_PX, left, PORTRAIT_REACH)
	else:
		_craft_word.place(CRAFT_AT, WORD_PX)


## 動かさずに1枚を立てる。
func _stand(card: CardData) -> void:
	_selected = card
	_dune.choose(card, false)
	_glass.stand(card)
	_card.show_card(card, false)
	_dress()
	_start_demo()


## 砂丘の1つを押した。いまの1枚が砂に崩れ、押した器が日の前へ飛んで立つ。
func _pick(card: CardData) -> void:
	if card == _selected:
		return
	_selected = card
	_dune.choose(card)
	_card.show_card(card)
	_dress()
	_start_demo()
	_glass.leave()
	var piece := _dune.piece_of(card)
	if piece == null:
		_glass.arrive(card)
		return
	var goal := _glass.body_rect()
	var painter := func(shape: PaintedShape) -> void: AlmanacPiece.paint(shape, goal.size.y, card)
	VesselFlight.fly_shape(self, painter, piece.body_rect(), goal, _land.bind(card))


## 飛んでいるあいだに別の1枚を選んだら、先に着いたほうは立てない。
func _land(card: CardData) -> void:
	if card == _selected:
		_glass.arrive(card)


func _start_demo() -> void:
	if not portrait and _selected != null:
		_demo.show_card(_selected, -1, DEMO_WAIT)
	else:
		_demo.stop()


func _on_order_picked(index: int) -> void:
	if index == _order:
		return
	_order = index as Order
	_dune.show_sections(_sections(), true)


## 一覧の区切り。テーマ順だけが、テーマごとの見出しを持つ。
func _sections() -> Array[Dictionary]:
	match _order:
		Order.COST:
			return [{"cards": CardLibrary.sorted_by_cost()}]
		Order.POOL:
			return [{"cards": CardLibrary.sorted_by_pool_index()}]
	var copies := func(card: CardData) -> int: return AccountService.card_count(card.id)
	var made: Array[Dictionary] = []
	for group in AlmanacGroups.by_theme(CardLibrary.all_cards()):
		var cards: Array[CardData] = group["cards"]
		var note := AlmanacGroups.owned_text(AlmanacGroups.owned_kinds(cards, copies), cards.size())
		made.append({"name": group["name"], "note": note, "cards": cards})
	return made


static func _first_owned() -> CardData:
	var cards := CardLibrary.sorted_by_cost()
	for card in cards:
		if AccountService.card_count(card.id) > 0:
			return card
	return cards[0]


func _draw_count() -> void:
	var at := PORTRAIT_COUNT_AT if portrait else COUNT_AT
	var px := PORTRAIT_COUNT_PX if portrait else COUNT_PX
	var soft := SandPalette.today().soft
	SandText.line(_count, _count_text(), at, px, soft, HORIZONTAL_ALIGNMENT_RIGHT)
