class_name LearnPager
extends SandScreen
## 1ページずつ送って読む画面の土台(GameDesign.md 16章・20章 / Architecture.md 10.6節)。空に見出しと文、
## 板に「次へ」と「前へ」、手前の砂に章や項目の字。横に払っても送れる。
##
## 継いだ側は `_plan_of()` で座標の組を、`_words()` ほかでページの中身を答え、`_show_page()` で見本を替える。

signal back_pressed

const NEXT := "次へ"
const PREVIOUS := "前へ"
const CLOSE := "閉じる"
const COUNT := "%d/%d"
## ページが替わるとき、見出しと文が進む向きから入る。
const PAGE_SHIFT := 22.0
const PAGE_SECONDS := 0.22

var page := 0
var _plan := Plan.new()
var _back: SandWord
var _links: Array[SandWord] = []
var _items: Array[SandWord] = []
var _text := PaintedShape.new(_paint_text)
var _next := SandSlab.make(NEXT, Vector2.ZERO, UiPalette.T_BODY, SandSlab.Kind.MAIN)
var _previous := SandSlab.make(PREVIOUS, Vector2.ZERO, UiPalette.T_BODY, SandSlab.Kind.SIDE)
var _swipe := SandSwipe.new()
var _tween: Tween


## 横と縦の座標の組。字の位置は足元の線。
class Plan:
	extends RefCounted
	var back_at := Vector2(56.0, 60.0)
	var back_px := 34
	## 右上に並べる、ほかの覚える画面への字(右端から)。
	var link_at := Vector2(1224.0, 54.0)
	var link_px := 19
	var link_gap := 34.0
	var link_reach := SandWord.REACH
	var previous := Rect2(44.0, 512.0, 150.0, 92.0)
	var next := Rect2(208.0, 512.0, 1028.0, 92.0)
	var next_px := 46
	var note_px := 18
	var tail_px := 22
	var side_px := 22
	## 砂の字。`columns` が 0 なら1行に流し、そうでなければ段に並べる。
	var items_at := Vector2(56.0, 674.0)
	var items_px := 20
	var items_gap := 36.0
	var items_reach := Vector2(14.0, 18.0)
	var columns := 0
	var cell := Vector2.ZERO
	## 見出しと文。
	var heading_at := Vector2(704.0, 168.0)
	var heading_px := 40
	var heading_leading := 1.32
	var body_drop := 20.0
	var body_px := 20
	var body_leading := 1.7
	var room := 520.0


## 縦の、2つの画面で同じ所。
static func upright(plan: Plan) -> Plan:
	plan.back_at = Vector2(30.0, 80.0)
	plan.back_px = 44
	plan.link_at = Vector2(688.0, 74.0)
	plan.link_px = 24
	plan.link_gap = 26.0
	plan.link_reach = Vector2(12.0, 26.0)
	plan.previous = Rect2(24.0, 884.0, 150.0, 112.0)
	plan.next = Rect2(188.0, 884.0, 508.0, 112.0)
	plan.next_px = 50
	plan.note_px = 23
	plan.tail_px = 28
	plan.side_px = 28
	plan.items_at = Vector2(40.0, 1078.0)
	plan.items_px = 25
	plan.items_reach = Vector2(12.0, 28.0)
	plan.columns = 3
	plan.cell = Vector2(224.0, 80.0)
	return plan


func _init(pose_name: String, title: String) -> void:
	super(pose_name)
	visible = false
	_back = SandWord.make_back(title)
	for slab: SandSlab in [_previous, _next]:
		_view.ledge(0).add_child(slab)
	for part: CanvasItem in [_text, _back]:
		face.add_child(part)


func _ready() -> void:
	EscClose.attach(self, back_pressed.emit)
	_back.pressed.connect(back_pressed.emit)
	_next.pressed.connect(_on_next)
	_previous.pressed.connect(turn.bind(-1))
	for title: String in _words():
		var item := SandWord.make(title, SandWord.On.SAND, false)
		item.quiet = true
		item.pressed.connect(func() -> void: go_to(_first_of(_items.find(item))))
		_items.append(item)
		face.add_child(item)
	apply_orientation(ScreenOrientation.is_portrait())


## 開くたびに `Main` が呼ぶ。常に先頭から(進捗は保存しない)。
func open() -> void:
	page = 0
	_show(0)


func turn(by: int) -> void:
	go_to(page + by)


func go_to(to: int) -> void:
	var goal := clampi(to, 0, _count() - 1)
	if goal == page:
		return
	var way := signi(goal - page)
	page = goal
	_show(way)


## 右上に、ほかの覚える画面への字を足す。後に足したものほど左に並ぶ。
func _link(text: String, request: Signal) -> void:
	var word := SandWord.make(text, SandWord.On.NIGHT)
	word.pressed.connect(request.emit)
	_links.append(word)
	face.add_child(word)


# --- 継いだ側が答えるもの ---------------------------------------------------


func _plan_of(_portrait: bool) -> Plan:
	return Plan.new()


## 砂に並べる章や項目の字。
func _words() -> Array[String]:
	return []


func _count() -> int:
	return _words().size()


## `at` 番目のページが属する字と、その字の先頭のページ。
func _word_of(at: int) -> int:
	return at


func _first_of(word: int) -> int:
	return word


func _heading() -> String:
	return ""


func _body() -> String:
	return ""


## 「次へ」に添える、次のページの名前。
func _next_name() -> String:
	return _words()[_word_of(page + 1)]


## 見本を替える。`way` は進んだ向き。0 なら動かさずに置き直す(開いたときと、縦横が替わったとき)。
func _show_page(_way: int) -> void:
	pass


# --- 送る ---------------------------------------------------------------


func _on_next() -> void:
	if page >= _count() - 1:
		back_pressed.emit()
	else:
		turn(1)


func _gui_input(event: InputEvent) -> void:
	var way := _swipe.feed(event)
	if way != 0:
		turn(way)


func _show(way: int) -> void:
	var last := page >= _count() - 1
	_next.label = CLOSE if last else NEXT
	_next.note = "" if last else _next_name()
	_next.tail = COUNT % [page + 1, _count()]
	_previous.disabled = page == 0
	for slab: SandSlab in [_next, _previous]:
		slab.queue_redraw()
	for i in _items.size():
		_items[i].chosen = i == _word_of(page)
	_text.repaint()
	_slide_text(way)
	_show_page(way)


func _slide_text(way: int) -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_text.position = Vector2.ZERO
	_text.modulate.a = 1.0
	if way == 0:
		return
	_text.position.x = PAGE_SHIFT * way
	_text.modulate.a = 0.0
	_tween = create_tween().set_parallel()
	_tween.set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	_tween.tween_property(_text, "position:x", 0.0, PAGE_SECONDS)
	_tween.tween_property(_text, "modulate:a", 1.0, PAGE_SECONDS)


# --- 置く ---------------------------------------------------------------


func _compose() -> void:
	if not is_node_ready():
		return
	_plan = _plan_of(portrait)
	_back.place(_plan.back_at, _plan.back_px)
	var link_at := _plan.link_at
	for word in _links:
		word.place(link_at, _plan.link_px, HORIZONTAL_ALIGNMENT_RIGHT, _plan.link_reach)
		link_at.x -= word.size.x + _plan.link_gap
	_place_slab(_next, _plan.next, _plan.next_px)
	_place_slab(_previous, _plan.previous, _plan.side_px)
	_next.note_font = _plan.note_px
	_next.note_below = portrait
	_next.tail_font = _plan.tail_px
	_place_items()
	_show(0)


static func _place_slab(slab: SandSlab, area: Rect2, px: int) -> void:
	slab.position = area.position
	slab.custom_minimum_size = area.size
	slab.size = area.size
	slab.font_size = px


func _place_items() -> void:
	var at := _plan.items_at
	for i in _items.size():
		if _plan.columns > 0:
			at = _plan.items_at + Vector2(i % _plan.columns, i / _plan.columns) * _plan.cell
		_items[i].place(at, _plan.items_px, HORIZONTAL_ALIGNMENT_LEFT, _plan.items_reach)
		at.x += _items[i].size.x + _plan.items_gap


## 見出しの下、文が始まる高さ(字の足元の線)。
func _body_top() -> float:
	var rows := SandText.paragraph(_heading(), _plan.heading_px, _plan.room).size()
	var foot := _plan.heading_at.y + (rows - 1) * _plan.heading_px * _plan.heading_leading
	return foot + _plan.body_drop + _plan.body_px * _plan.body_leading


func _paint_text(shape: PaintedShape) -> void:
	var palette := SandPalette.today()
	var at := _plan.heading_at
	for row in SandText.paragraph(_heading(), _plan.heading_px, _plan.room):
		_paint_heading(shape, row, at)
		at.y += _plan.heading_px * _plan.heading_leading
	at.y = _body_top()
	for row in SandText.paragraph(_body(), _plan.body_px, _plan.room):
		SandText.line(shape, row, at, _plan.body_px, palette.soft)
		at.y += _plan.body_px * _plan.body_leading


func _paint_heading(shape: PaintedShape, row: String, at: Vector2) -> void:
	SandText.line(shape, row, at, _plan.heading_px, SandPalette.today().text)
