class_name AlmanacDune
extends Control
## 全カードが立つ砂丘(GameDesign.md 9章「砂時計図鑑」)。見えている段だけを作り、送るのに合わせて使い回す
## (254種を全部置くと、部品と絵の控えが端末の記憶を使い切るため)。

signal picked(card: CardData)

const POSE := "book"
## 砂の縁より下。左右の余りはスクロールの棒のぶん。
const AREA := Rect2(604.0, 112.0, 668.0, 608.0)
const PORTRAIT_AREA := Rect2(6.0, 716.0, 708.0, 564.0)
const BAR_ROOM := 12.0
const COLUMNS := 7
const PORTRAIT_COLUMNS := 5
const PITCH := 128.0
const PORTRAIT_PITCH := 152.0
const TALL := 90.0
const PORTRAIT_TALL := 104.0
const NAME_PX := 14
const PORTRAIT_NAME_PX := 20
const NAME_DROP := 20.0
const PORTRAIT_NAME_DROP := 26.0
const HEADING := 44.0
const PORTRAIT_HEADING := 62.0
const HEADING_PX := 18
const PORTRAIT_HEADING_PX := 26
const BOTTOM_PAD := 24.0
## 器1つに要る幅(高さに対する比)。
const BODY_ROOM := 0.80
## 横に並んだ器の足元を、段の中で少しずつずらす。
const WAVE := 5.0
const WAVE_STEP := 1.9
const SPARE_ROWS := 1
## 尾根へ近づいた段を薄れさせる範囲(足元の、砂の縁からの高さ)。器の高さに対する比。
const FADE := Vector2(0.62, 1.02)
## 端から順に立つ、1つごとの遅れとその上限。
const STAGGER := 0.012
const STAGGER_MAX := 0.24
const DUST := 14
const DUST_AREA := Vector2(16.0, 3.0)
const DUST_VELOCITY := Vector2(0.0, -110.0)
const DUST_SPREAD := Vector2(110.0, 60.0)
const DUST_LIFE := 0.5


## 一覧の1段。見出しの段は `cards` が空。
class Row:
	extends RefCounted
	var top := 0.0
	var tall := 0.0
	var first := 0
	var cards: Array[CardData] = []
	## 1つごとの左端と幅。
	var lefts := PackedFloat32Array()
	var widths := PackedFloat32Array()
	var heading: AlmanacHeading


## 持っているかの問い合わせ: `func(card: CardData) -> bool`。撮影では全部を持っていることにする。
var owned := func(card: CardData) -> bool: return AccountService.card_count(card.id) > 0
var _portrait := false
var _sections: Array[Dictionary] = []
var _rows: Array[Row] = []
var _pieces: Dictionary[CardData, AlmanacPiece] = {}
var _idle: Array[AlmanacPiece] = []
var _chosen: CardData
var _ground: SandGround
var _scroll := ScrollContainer.new()
var _field := Control.new()
var _grains := SandGrains.new()


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	# 尾根に立つ器の頭は、砂の縁より上へ出る。
	_scroll.clip_contents = false
	_field.mouse_filter = Control.MOUSE_FILTER_PASS
	_scroll.add_child(_field)
	add_child(_scroll)
	add_child(_grains)
	TouchScroll.enable(_scroll)
	_scroll.get_v_scroll_bar().value_changed.connect(func(_value: float) -> void: _sync(false))


func arrange(portrait: bool) -> void:
	_portrait = portrait
	var area := PORTRAIT_AREA if portrait else AREA
	position = area.position
	size = area.size
	_scroll.size = area.size
	_ground = SandLand.ground_of(POSE)
	SandScroll.dress(_scroll)
	for card: CardData in _pieces.keys():
		_put_away(card)
	_build(false)


## `{"cards", "name"?, "note"?}` の並びを立てる。`moving` のとき、残るものは新しい位置へ滑る。
func show_sections(sections: Array[Dictionary], moving: bool) -> void:
	_sections = sections
	_scroll.scroll_vertical = 0
	_build(moving)


## 持っている枚数が変わったあとに、見えているものを入れ直す。
func refresh() -> void:
	for card: CardData in _pieces.keys():
		_put_away(card)
	_build(false)


func choose(card: CardData, moving := true) -> void:
	if _pieces.has(_chosen):
		_pieces[_chosen].choose(false)
	_chosen = card
	if _pieces.has(card):
		_pieces[card].choose(true, moving)


## いま見えている器。無ければ null。
func piece_of(card: CardData) -> AlmanacPiece:
	var piece: AlmanacPiece = _pieces.get(card)
	return piece if piece != null and piece.modulate.a >= 1.0 else null


## そのカードの段が見えるところまで、動かさずに送る。
func reveal(card: CardData) -> void:
	for row in _rows:
		if row.cards.has(card):
			var spare := (_scroll.size.y - row.tall) * 0.5
			_scroll.scroll_vertical = roundi(maxf(row.top - spare, 0.0))
			_sync(false)
			return


func _columns() -> int:
	return PORTRAIT_COLUMNS if _portrait else COLUMNS


func _tall() -> float:
	return PORTRAIT_TALL if _portrait else TALL


func _build(moving: bool) -> void:
	for row in _rows:
		if row.heading != null:
			row.heading.queue_free()
	_rows.clear()
	var top := 0.0
	var number := 1
	for section in _sections:
		if section.has("name"):
			var head := Row.new()
			head.top = top
			head.tall = PORTRAIT_HEADING if _portrait else HEADING
			head.heading = AlmanacHeading.new(section["name"], section["note"])
			_field.add_child(head.heading)
			var px := PORTRAIT_HEADING_PX if _portrait else HEADING_PX
			head.heading.position = Vector2(0.0, top)
			head.heading.fit(Vector2(size.x - BAR_ROOM, head.tall), px)
			_rows.append(head)
			top += head.tall
		var cards: Array[CardData] = section["cards"]
		for at in range(0, cards.size(), _columns()):
			var row := Row.new()
			row.top = top
			row.tall = PORTRAIT_PITCH if _portrait else PITCH
			row.first = number + at
			row.cards = cards.slice(at, at + _columns())
			_measure(row)
			_rows.append(row)
			top += row.tall
		number += cards.size()
	_field.custom_minimum_size = Vector2(size.x - BAR_ROOM, top + BOTTOM_PAD)
	_sync(moving)


func _sync(moving: bool) -> void:
	if size.y <= 0.0 or _ground == null:
		return
	var offset := float(_scroll.scroll_vertical)
	var room := (PORTRAIT_PITCH if _portrait else PITCH) * SPARE_ROWS
	var wanted: Dictionary[CardData, bool] = {}
	var shown: Array[Row] = []
	for row in _rows:
		if row.top + row.tall < offset or row.top > offset + size.y + room:
			continue
		shown.append(row)
		for card in row.cards:
			wanted[card] = true
	for card: CardData in _pieces.keys():
		if not wanted.has(card):
			_put_away(card)
	var fresh := 0
	for row in shown:
		for i in row.cards.size():
			var card := row.cards[i]
			var at := _spot(row, i)
			if not _pieces.has(card):
				_bring(card, row.first + i, at, row.widths[i])
				if moving:
					_pieces[card].stand_up(minf(fresh * STAGGER, STAGGER_MAX))
				fresh += 1
			elif moving:
				_fit(_pieces[card], row.widths[i])
				_pieces[card].show_card(card, row.first + i, not owned.call(card))
				_pieces[card].choose(card == _chosen, false)
				_pieces[card].glide(at)
	_follow(offset)


## 名前の長いカードへ、同じ段の短いカードから幅を回す(どの名前も同じ大きさで読めるように)。
func _measure(row: Row) -> void:
	var pitch := (size.x - BAR_ROOM) / _columns()
	var px := PORTRAIT_NAME_PX if _portrait else NAME_PX
	var needs := PackedFloat32Array()
	for card in row.cards:
		var wide := SandText.width_of(card.display_name, px) + AlmanacPiece.NAME_GAP
		needs.append(maxf(wide if owned.call(card) else 0.0, _tall() * BODY_ROOM))
	while needs.size() < _columns():
		needs.append(0.0)
	row.widths = DeckBed.share(needs, pitch)
	var left := 0.0
	for wide in row.widths:
		row.lefts.append(left)
		left += wide


func _spot(row: Row, column: int) -> Vector2:
	var wave := WAVE * sin((row.first + column) * WAVE_STEP)
	return Vector2(row.lefts[column], row.top + wave)


func _bring(card: CardData, number: int, at: Vector2, wide: float) -> void:
	var piece: AlmanacPiece
	if _idle.is_empty():
		piece = AlmanacPiece.new()
		# 指で送るのを、器の上からでも始められるようにする。
		piece.mouse_filter = Control.MOUSE_FILTER_PASS
		piece.picked.connect(picked.emit)
		piece.poked.connect(_blow)
		_field.add_child(piece)
	else:
		piece = _idle.pop_back()
	_fit(piece, wide)
	piece.show_card(card, number, not owned.call(card))
	piece.settle(at)
	piece.visible = true
	piece.choose(card == _chosen, false)
	piece.sit(_ground, _on_screen(piece))
	_pieces[card] = piece


func _fit(piece: AlmanacPiece, wide: float) -> void:
	var shape := Vector2(wide, PORTRAIT_PITCH if _portrait else PITCH)
	var px := PORTRAIT_NAME_PX if _portrait else NAME_PX
	piece.fit(shape, _tall(), px, PORTRAIT_NAME_DROP if _portrait else NAME_DROP)


func _put_away(card: CardData) -> void:
	var piece := _pieces[card]
	_pieces.erase(card)
	piece.visible = false
	_idle.append(piece)


## 器の足元の、画面の上の位置。
func _on_screen(piece: AlmanacPiece) -> Vector2:
	return position + piece.goal + piece.foot() - Vector2(0.0, _scroll.scroll_vertical)


## 送った量に合わせて、足元の砂を地形へ合わせ直し、尾根へ近づいた段を薄れさせる。
func _follow(offset: float) -> void:
	for piece: AlmanacPiece in _pieces.values():
		piece.slide(_on_screen(piece))
		piece.modulate.a = _shade(piece.goal.y + piece.foot().y - offset)
	for row in _rows:
		if row.heading != null:
			row.heading.modulate.a = _shade(row.top + row.tall - offset + _tall() * FADE.x)


func _shade(from_crest: float) -> float:
	return smoothstep(FADE.x * _tall(), FADE.y * _tall(), from_crest)


func _blow(at: Vector2) -> void:
	var palette := SandPalette.today()
	var colors := [palette.sand_hi, palette.sand_mid]
	var spray := SandGrains.spray(DUST, colors, DUST_AREA, DUST_VELOCITY)
	spray.spread = DUST_SPREAD
	spray.life = DUST_LIFE
	_grains.burst(at - global_position, spray)
	SoundBank.play(SoundBank.Sfx.SETTLE)
