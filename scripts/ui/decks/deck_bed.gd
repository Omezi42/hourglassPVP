class_name DeckBed
extends Control
## 編成中のデッキ(GameDesign.md 9章「デッキ編集」)。手前の砂に、入れたカードがコスト順に立つ。
## 横は1段、13種からは2段。縦は5列で、収まらなければ縦に送る。

signal picked(piece: DeckPiece)
signal aimed(piece: DeckPiece)
signal left
signal lifted(piece: DeckPiece, at: Vector2)

const AREA := Rect2(0.0, 512.0, 1280.0, 204.0)
const PORTRAIT_AREA := Rect2(4.0, 858.0, 712.0, 418.0)
## 横の並びの左右に空ける幅(外へ出るコストの印が切れないように)。
const SIDE := 26.0
const ONE_ROW := 12
const STEP := 112.0
## 1段で間隔が詰まるとき、隣と重ならないように器を縮める割合。
const TALL_PER_STEP := 1.0
const ONE_TALL := 126.0
## 1段のときの、器の足元までの高さ。
const ONE_FOOT := 156.0
## 1段のとき、両端を下げて砂丘の丸みに沿わせる量。
const ARCH := 16.0
const TWO_TALL := 68.0
const TWO_PITCH := 101.0
const NAME_PX := 15
const NAME_DROP := 17.0
const PORTRAIT_COLUMNS := 5
const PORTRAIT_PITCH := Vector2(140.0, 146.0)
const PORTRAIT_TALL := 100.0
const PORTRAIT_NAME_PX := 20
const PORTRAIT_NAME_DROP := 22.0
## 隣の名前とのあいだと、器1つに要る幅(高さに対する比)。
const NAME_GAP := 8.0
const BODY_ROOM := 0.92
const GLIDE_SECONDS := 0.22

const EMPTY := "上の札を押すと、ここに並びます"
const EMPTY_PX := Vector2i(19, 25)

var _pieces: Array[DeckPiece] = []
var _portrait := false
var _scroll := ScrollContainer.new()
var _field := Control.new()


func _init() -> void:
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.mouse_filter = Control.MOUSE_FILTER_PASS
	_field.mouse_filter = Control.MOUSE_FILTER_PASS
	_scroll.add_child(_field)
	add_child(_scroll)
	TouchScroll.enable(_scroll)


func arrange(portrait: bool) -> void:
	_portrait = portrait
	var area := PORTRAIT_AREA if portrait else AREA
	position = area.position
	size = area.size
	_scroll.size = area.size
	SandScroll.dress(_scroll)
	_lay(false)


## `deck` の中身に合わせる。`moving` のとき、残るものは新しい位置へ滑り、増えたものは砂から立つ。
## `coming` はいま飛んでくるカード。着くまでは、場所だけ空けて待つ(`land()`)。
func show_deck(deck: Array, moving: bool, coming: CardData = null) -> void:
	var counts := {}
	for card: CardData in deck:
		counts[card] = int(counts.get(card, 0)) + 1
	for piece in _pieces.duplicate():
		if not counts.has(piece.card):
			_pieces.erase(piece)
			piece.queue_free()
	for card: CardData in counts:
		var piece := piece_of(card)
		if piece == null:
			piece = _add(card)
			piece.count = counts[card]
			if moving:
				piece.rise(0.0)
				if card != coming:
					piece.stand_up()
		elif card != coming:
			piece.set_count(counts[card])
	_pieces.sort_custom(
		func(a: DeckPiece, b: DeckPiece) -> bool: return CardLibrary.compare_by_cost(a.card, b.card)
	)
	_lay(moving)


func _add(card: CardData) -> DeckPiece:
	var piece := DeckPiece.new(card)
	piece.picked.connect(picked.emit)
	piece.aimed.connect(aimed.emit)
	piece.left.connect(left.emit)
	piece.lifted.connect(lifted.emit)
	_pieces.append(piece)
	_field.add_child(piece)
	# 置き場所が決まるまでは、滑らずにその場へ出る。
	piece.set_meta(&"fresh", true)
	return piece


func piece_of(card: CardData) -> DeckPiece:
	for piece in _pieces:
		if piece.card == card:
			return piece
	return null


## そのカードの器の高さ。まだ立っていなければ、ほかの器と同じ高さ。
func tall_of(card: CardData) -> float:
	var piece := piece_of(card)
	if piece == null and not _pieces.is_empty():
		piece = _pieces[0]
	if piece != null:
		return piece.tall()
	return PORTRAIT_TALL if _portrait else ONE_TALL


## 飛んできたカードが着いた。`count` はいまの枚数。
func land(card: CardData, count: int) -> void:
	var piece := piece_of(card)
	if piece == null:
		return
	piece.stand_up()
	piece.set_count(count)


## 1枚が引き抜かれた。`count` は残りの枚数。残りが無ければ、場所だけを空けて待つ。
func hold_out(card: CardData, count: int) -> void:
	var piece := piece_of(card)
	if count > 0:
		piece.set_count(count)
	else:
		piece.rise(0.0)


## そのカードの器が落ち着く範囲(画面の上)。滑っている途中でも、着く先を返す。
func seat_rect(card: CardData) -> Rect2:
	var piece := piece_of(card)
	if piece == null:
		return Rect2(get_global_rect().get_center(), Vector2.ZERO)
	var seat := piece.body_rect()
	seat.position += piece.goal - piece.position
	return seat


## 縦に送る並びで、その札が見えるところまで動かす。
func reveal(card: CardData) -> void:
	var piece := piece_of(card)
	if piece != null:
		_scroll.ensure_control_visible(piece)


func _lay(moving: bool) -> void:
	queue_redraw()
	var count := _pieces.size()
	var rows := 1 if count <= ONE_ROW else 2
	var per_row := maxi(ceili(count / float(rows)), 1)
	var pitch := Vector2(minf(STEP, (size.x - SIDE * 2.0) / per_row), TWO_PITCH)
	var tall := TWO_TALL if rows > 1 else minf(ONE_TALL, pitch.x * TALL_PER_STEP)
	if _portrait:
		per_row = PORTRAIT_COLUMNS
		rows = ceili(count / float(per_row))
		pitch = PORTRAIT_PITCH
		tall = PORTRAIT_TALL
	elif rows == 1:
		pitch.y = ONE_FOOT + NAME_DROP + NAME_PX * 0.5
	for row in rows:
		_lay_row(_pieces.slice(row * per_row, (row + 1) * per_row), row, pitch, tall, moving)
	_field.custom_minimum_size = Vector2(0.0, rows * pitch.y if _portrait else size.y)


func _lay_row(
	pieces: Array[DeckPiece], row: int, pitch: Vector2, tall: float, moving: bool
) -> void:
	var name_px := PORTRAIT_NAME_PX if _portrait else NAME_PX
	var drop := PORTRAIT_NAME_DROP if _portrait else NAME_DROP
	var widths := _widths(pieces, pitch.x, tall, name_px)
	var at := Vector2(0.0, row * pitch.y)
	if not _portrait:
		at.x = (size.x - pitch.x * pieces.size()) * 0.5
	for i in pieces.size():
		var piece := pieces[i]
		piece.fit(Vector2(widths[i], pitch.y), tall, name_px, drop)
		piece.yields = _portrait
		var goal := at
		if not _portrait and pitch.y > TWO_PITCH:
			goal.y += ARCH * (1.0 - sin(PI * (at.x + widths[i] * 0.5) / size.x))
		piece.goal = goal
		if moving and not piece.has_meta(&"fresh"):
			piece.glide(goal, GLIDE_SECONDS)
		else:
			piece.settle(goal)
		piece.remove_meta(&"fresh")
		at.x += widths[i]


## 名前の長いカードへ、同じ段の短いカードから幅を回す。どれも足りていれば等間隔。
static func _widths(
	pieces: Array[DeckPiece], pitch: float, tall: float, name_px: int
) -> PackedFloat32Array:
	var needs := PackedFloat32Array()
	for piece in pieces:
		var wide := SandText.width_of(piece.card.display_name, name_px) + NAME_GAP
		needs.append(maxf(wide, tall * BODY_ROOM))
	return share(needs, pitch)


## 1つ `pitch` ずつの幅を、足りないものへ余っているものから回す。合計は変わらない。
static func share(needs: PackedFloat32Array, pitch: float) -> PackedFloat32Array:
	var lacking := 0.0
	var spare := 0.0
	for need in needs:
		lacking += maxf(need - pitch, 0.0)
		spare += maxf(pitch - need, 0.0)
	var moved := minf(lacking, spare)
	var widths := PackedFloat32Array()
	for need in needs:
		if need > pitch:
			widths.append(pitch + (need - pitch) * moved / lacking)
		else:
			widths.append(pitch - (pitch - need) * moved / maxf(spare, 1.0))
	return widths


func _draw() -> void:
	if not _pieces.is_empty():
		return
	var px := EMPTY_PX.y if _portrait else EMPTY_PX.x
	var at := Vector2(size.x * 0.5, size.y * 0.5)
	var ink := SandPalette.today().ink_soft
	SandText.line(self, EMPTY, at, px, ink, HORIZONTAL_ALIGNMENT_CENTER)
