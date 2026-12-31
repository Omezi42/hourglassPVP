class_name CardDeckEditorScreen
extends SandScreen
## デッキ編集(GameDesign.md 9章「デッキ編集」)。空に全カードの一覧、板に名前・枚数・「保存する」、
## 手前の砂に入れたカードが立つ。札を押すと器が砂へ飛んで立ち、砂の器を押すと一覧へ戻る。

signal back_pressed
## 持っていないカードを押して、ショップへ進むと決めた(GameDesign.md 21章)。
signal shop_requested(set_id: String)

const POSE := "editor"
const TITLE := "デッキ編集"
const FILTER := "絞り込み"
const FILTERED := "絞り込み %d"
const PRESET := "プリセット"
const SHARE := "共有"
const KINDS := "%d種"
const SOME_KINDS := "%d / %d種"
const NOT_OWNED := "まだ持っていないカード"
const NOT_OWNED_NOTE := "「%s」のカードです。%s"
const PACK_NOTE := "「%s」のカードです。ショップのパックから出ます。"
const TO_SHOP := "ショップへ"
const CLOSE := "閉じる"

const BACK_AT := Vector2(56.0, 60.0)
const BACK_PX := 34
const PORTRAIT_BACK_AT := Vector2(30.0, 80.0)
const PORTRAIT_BACK_PX := 44
const KINDS_AT := Vector2(292.0, 57.0)
const KINDS_PX := 16
const PORTRAIT_KINDS_AT := Vector2(32.0, 122.0)
const PORTRAIT_KINDS_PX := 21
const WORD_AT := Vector2(1228.0, 56.0)
const WORD_PX := 18
const WORD_GAP := 34.0
const PORTRAIT_WORD_AT := Vector2(692.0, 76.0)
const PORTRAIT_WORD_PX := 24
const PORTRAIT_WORD_GAP := 30.0
const PORTRAIT_REACH := Vector2(12.0, 26.0)
const WALL := Rect2(48.0, 82.0, 1194.0, 344.0)
const WALL_COLUMNS := 9
const WALL_GAP := Vector2(14.0, 14.0)
const PORTRAIT_WALL := Rect2(22.0, 138.0, 686.0, 568.0)
const PORTRAIT_WALL_COLUMNS := 5
const PORTRAIT_WALL_GAP := Vector2(12.0, 14.0)
## 戻る先の札が見えていないとき、器がその場で沈む深さ(器の高さに対する比)。
const SINK := 0.7

var _filter := CardDeckFilter.new()
var _preset_picker := CardPresetPicker.new()
var _share_panel := CardDeckSharePanel.new()
var _craft := CraftModal.new()
var _shop_confirm: ConfirmModal
## ショップへの導線を出している最中のカードセット。
var _pending_set := ""
## 一覧に並べるカード(コスト順)。
var _pool: Array[CardData] = CardLibrary.sorted_by_cost()
## 編成中のデッキ。同じ CardData が最大2つ入る。
var _deck: Array = []
## 編集中のデッキが一覧の何番目か。-1 は新規作成(保存すると末尾へ追加する)。
var _index := -1
var _kinds := ""
var _back := SandWord.make_back(TITLE)
var _filter_word := SandWord.make(FILTER, SandWord.On.NIGHT)
var _preset_word := SandWord.make(PRESET, SandWord.On.NIGHT)
var _share_word := SandWord.make(SHARE, SandWord.On.NIGHT)
var _head := Control.new()
var _wall := CardWall.new()
var _plank := DeckPlank.new()
var _bed := DeckBed.new()
var _reader := CardReader.new()
var _carry := DeckCarry.new(_bed, _wall)


func _init() -> void:
	super(POSE)
	_head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_head.draw.connect(_draw_head)
	# 一覧の下の端は板の奥へ、板の下の端は手前の砂の奥へ隠れる。
	middle.add_child(_wall)
	middle.add_child(_plank)
	var sand := PlankSand.new(POSE)
	_view.over_sand().add_child(sand)
	_plank.take_sand(sand)
	for part: Control in [_head, _bed, _back, _filter_word, _preset_word, _share_word]:
		face.add_child(part)
	add_child(_reader)
	add_child(_carry)


func _ready() -> void:
	EscClose.attach(self, back_pressed.emit)
	_back.pressed.connect(back_pressed.emit)
	# 押した字の位置から膨らんで開く(GameDesign.md 9章「操作への反応」)。
	_filter_word.pressed.connect(_filter.open)
	_preset_word.pressed.connect(_preset_picker.open)
	_share_word.pressed.connect(func() -> void: _share_panel.open(_deck, _plank.deck_name()))
	_plank.save_pressed.connect(_save)
	_wall.dress = _dress_tile
	_wall.picked.connect(_on_tile_picked)
	_wall.aimed.connect(func(tile: CardTile) -> void: _read(tile.card, tile.get_global_rect()))
	_wall.left.connect(_reader.leave)
	_bed.picked.connect(func(piece: DeckPiece) -> void: _take_out(piece.card))
	_bed.aimed.connect(func(piece: DeckPiece) -> void: _read(piece.card, piece.body_rect()))
	_bed.left.connect(_reader.leave)
	_wall.lifted.connect(_on_lifted)
	_bed.lifted.connect(_on_pulled)
	_carry.entered.connect(_make_room)
	_carry.exited.connect(func(_card: CardData) -> void: _bed.show_deck(_deck, true))
	_carry.dropped.connect(_on_carried)
	_carry.put_back.connect(_bring)
	_carry.taken.connect(func(_card: CardData) -> void: _tell_taken())
	_build_modals()
	_rehearse_reading()
	apply_orientation(ScreenOrientation.is_portrait())
	open()


## 読む札の大きさの字は、初めて描くコマに形を起こすので長く止まる。この画面を初めて描くとき
## (`Main.warm_up()` がタイトルの裏で描く)に、見えない1枚を描いて済ませる。
func _rehearse_reading() -> void:
	var unit := CardReader.UNIT_PORTRAIT if ScreenOrientation.is_portrait() else CardReader.UNIT
	var card := ReadCard.new(_pool[0], CardFaceInk.WIDTH * unit * TextSize.factor())
	card.modulate.a = 0.0
	card.draw.connect(card.queue_free, CONNECT_ONE_SHOT)
	add_child(card)


## モーダルは最後に足す(後から足した子ほど手前に描かれるため)。
func _build_modals() -> void:
	_filter.changed.connect(_apply_filter)
	_preset_picker.picked.connect(
		func(preset_id: String) -> void: _set_deck(CardPresetDecks.deck_of(preset_id))
	)
	_share_panel.loaded.connect(_set_deck)
	_shop_confirm = ConfirmModal.new()
	_shop_confirm.confirmed.connect(
		func() -> void:
			if not _pending_set.is_empty():
				shop_requested.emit(_pending_set)
	)
	_craft.crafted.connect(func(_card: CardData) -> void: refresh_ownership())
	_craft.shop_requested.connect(shop_requested.emit)
	for modal: Control in [_filter, _preset_picker, _share_panel, _shop_confirm, _craft]:
		add_child(modal)


## 保存済みのデッキを1つ読み込んで開く。index が範囲外なら新規作成として開く。
func open(index: int = -1) -> void:
	var decks := CardDeckSave.list_decks()
	var known := index >= 0 and index < decks.size()
	_index = index if known else -1
	_deck = (decks[index]["cards"] as Array).duplicate() if known else []
	_plank.set_deck_name(str(decks[index]["name"]) if known else CardDeckSave.next_default_name())
	_reader.hide_now()
	_bed.show_deck(_deck, false)
	_plank.show_count(_deck.size(), false)
	_apply_filter()


## ショップから戻ったとき。購入していれば、そのセットのカードをここで足せるようにする。
## 編成中のデッキは開き直さずそのまま残す。
func refresh_ownership() -> void:
	_wall.refresh()


func _compose() -> void:
	if not is_node_ready():
		return
	_reader.hide_now()
	_carry.cancel()
	if portrait:
		_back.place(PORTRAIT_BACK_AT, PORTRAIT_BACK_PX)
		_wall.arrange(PORTRAIT_WALL, PORTRAIT_WALL_COLUMNS, PORTRAIT_WALL_GAP, true)
	else:
		_back.place(BACK_AT, BACK_PX)
		_wall.arrange(WALL, WALL_COLUMNS, WALL_GAP)
	_plank.arrange(portrait)
	_bed.arrange(portrait)
	_place_words()
	_head.queue_redraw()


func _place_words() -> void:
	var at := PORTRAIT_WORD_AT if portrait else WORD_AT
	var px := PORTRAIT_WORD_PX if portrait else WORD_PX
	var reach := PORTRAIT_REACH if portrait else SandWord.REACH
	for word: SandWord in [_share_word, _preset_word, _filter_word]:
		word.place(at, px, HORIZONTAL_ALIGNMENT_RIGHT, reach)
		at.x = word.position.x - (PORTRAIT_WORD_GAP if portrait else WORD_GAP)


func _draw_head() -> void:
	var at := PORTRAIT_KINDS_AT if portrait else KINDS_AT
	var px := PORTRAIT_KINDS_PX if portrait else KINDS_PX
	SandText.line(_head, _kinds, at, px, SandPalette.today().soft)


## 運んでいる間は、通りがかりの札を読む大きさで出さない。
func _read(card: CardData, body: Rect2) -> void:
	if not _carry.is_carrying():
		_reader.show_card(card, body)


# --- 一覧 ---------------------------------------------------------------


func _apply_filter() -> void:
	var shown: Array[CardData] = _pool.filter(_filter.matches)
	var active := _filter.active_filter_count()
	_filter_word.label = FILTERED % active if active > 0 else FILTER
	_kinds = SOME_KINDS % [shown.size(), _pool.size()] if active > 0 else KINDS % _pool.size()
	_place_words()
	_head.queue_redraw()
	_wall.show_cards(shown)


## 持っている枚数が上限より少ない札は、持っている枚数を分母にする(1枚だけ持つ札は「1/1」で暗くなる)。
func _dress_tile(tile: CardTile) -> void:
	var limit := AccountService.deck_limit(tile.card)
	var shown_limit := limit if limit > 0 else CardOwnership.cap(tile.card)
	tile.show_count(_deck.count(tile.card), shown_limit, limit == 0)


# --- 出し入れ -----------------------------------------------------------


func _on_tile_picked(tile: CardTile) -> void:
	if tile.locked:
		tile.refuse()
		_offer_shop(tile.card)
	else:
		_put_in(tile.card)


func _put_in(card: CardData) -> void:
	var tile := _wall.tile_of(card)
	if _is_full(card):
		_refuse(tile)
	else:
		_bring(card, tile.vessel_rect() if tile != null else Rect2())


func _is_full(card: CardData) -> bool:
	return (
		_deck.size() >= MatchState.DECK_SIZE or _deck.count(card) >= AccountService.deck_limit(card)
	)


## 入らない札は、首を振り、理由を示す数字(「2/2」か板の枚数)が跳ねる。
func _refuse(tile: CardTile) -> void:
	if tile != null:
		tile.refuse()
	if _deck.size() >= MatchState.DECK_SIZE:
		_plank.punch()


## デッキへ入れる。器が `from`(画面の上)から砂丘へ飛んで立つ。面積が無ければ、その場で立つ。
func _bring(card: CardData, from: Rect2) -> void:
	_reader.hide_now()
	_deck.append(card)
	_wall.refresh()
	_plank.show_count(_deck.size(), true)
	if not from.has_area():
		_bed.show_deck(_deck, true)
		return
	var has_seat := _bed.piece_of(card) != null
	_bed.show_deck(_deck, true, card)
	if not has_seat:
		await _show_seat(card)
	var landed := func() -> void: _bed.land(card, _deck.count(card))
	VesselFlight.fly(self, card, from, _bed.seat_rect(card), landed)


## 縦の並びは、段が増えたぶんの送れる範囲が決まってから、着く場所を見せる。
func _show_seat(card: CardData) -> void:
	await get_tree().process_frame
	_bed.reveal(card)


# --- 運ぶ ---------------------------------------------------------------


func _on_lifted(tile: CardTile, at: Vector2) -> void:
	if _is_full(tile.card):
		_refuse(tile)
		return
	_carry.lift(tile, at)
	_reader.hide_now()


## 運んでいる札が砂丘へ入った。入る場所を空けて待つ。
func _make_room(card: CardData) -> void:
	_bed.show_deck(_deck + [card], true, card)
	_show_seat(card)


func _on_carried(card: CardData, from: Rect2) -> void:
	SoundBank.play(SoundBank.Sfx.BUTTON)
	_bring(card, from)


## 砂丘の器を引き抜いた。運んでいるあいだはデッキから外しておき、砂丘で離せば `_bring()` で戻る。
func _on_pulled(piece: DeckPiece, at: Vector2) -> void:
	if _carry.is_carrying():
		return
	var card := piece.card
	_carry.pull(piece, at)
	_deck.remove_at(_deck.find(card))
	_bed.hold_out(card, _deck.count(card))
	_reader.hide_now()


func _tell_taken() -> void:
	SoundBank.play(SoundBank.Sfx.BUTTON)
	_plank.show_count(_deck.size(), true)
	_wall.refresh()


func _take_out(card: CardData) -> void:
	var index := _deck.find(card)
	if index < 0:
		return
	_reader.hide_now()
	var from := _bed.seat_rect(card)
	_deck.remove_at(index)
	_bed.show_deck(_deck, true)
	_plank.show_count(_deck.size(), true)
	_wall.refresh()
	var tile := _wall.tile_of(card)
	var to := Rect2(from.position + Vector2(0.0, from.size.y * SINK), from.size)
	if tile != null:
		to = tile.vessel_rect()
	VesselFlight.fly(self, card, from, to, Callable(), true)


## 中身を丸ごと入れ替える(プリセット・デッキコード)。
func _set_deck(deck: Array) -> void:
	_deck = deck
	_bed.show_deck(_deck, true)
	_plank.show_count(_deck.size(), true)
	_wall.refresh()


## 持っていないカード。弾のカードは生成とパックへの導線を出す(GameDesign.md 15章・21章)。
func _offer_shop(card: CardData) -> void:
	_reader.hide_now()
	if CraftModal.craftable(card):
		_craft.open(card, true)
		return
	var set_name := CardSetLibrary.display_name(card.set_id)
	# パックに入らないテーマ(ソロモード・プレゼント)は、手に入れ方だけを伝える。
	if ShopCatalog.pack_of_set(card.set_id).is_empty():
		_pending_set = ""
		var note := NOT_OWNED_NOTE % [set_name, CardSetLibrary.description(card.set_id)]
		_shop_confirm.open_notice(NOT_OWNED, note, CLOSE)
		return
	_pending_set = card.set_id
	_shop_confirm.open_confirm(NOT_OWNED, PACK_NOTE % set_name, TO_SHOP, CLOSE)


## 30枚ちょうどのときだけ通す。枚数が足りないデッキで対局へ入れないようにするため。
func _save() -> void:
	if _deck.size() != MatchState.DECK_SIZE:
		return
	if _index >= 0:
		CardDeckSave.update_deck(_index, _plank.deck_name(), _deck)
	else:
		# 作ったばかりのデッキは、そのまま対局へ持って行けるよう選択の初期値にする。
		CardDeckSave.set_selected_index(CardDeckSave.add_deck(_plank.deck_name(), _deck))
	back_pressed.emit()
