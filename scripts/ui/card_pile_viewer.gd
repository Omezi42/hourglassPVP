class_name CardPileViewer
extends SandWindow
## 対局中にカードの束を見る窓(GameDesign.md 9章)。砕けた砂を数え直すほか、束から1枚を選ぶ効果
## (6章「墓地を読む効果」・スコープ・予兆・スパイ・ファントム)の選び先にもなる。
##
## 候補が少なければ、はじめから読む大きさで並べる。多ければ手札と同じ札を並べ、触れると読む札が立つ。

const WIDE := 836.0
const NARROW := 520.0
## 横に並べる枚数(少ないとき、多いとき)。
const COLUMNS := Vector2i(5, 6)
const PORTRAIT_COLUMNS := Vector2i(3, 4)
const GAP := 10.0
const EMPTY := "まだ何もありません"
const COUNT := "%s %d枚"
const KINDS := "×%d"
const GIVE_UP := "やめる"
## 読む大きさで並べる枚数の上限と、1枚の幅・間。
const FEW := 3
const PORTRAIT_FEW := 2
const READ := 226.0
const PORTRAIT_READ := 194.0
const READ_GAP := 24.0

var _cards: Array = []
## 札の並びごとの、束の中での位置(選ぶとき)か、同じ札の枚数(見るとき)。
var _numbers: Array[int] = []
var _note := ""
var _side := ""
var _on_pick := Callable()
var _on_cancel := Callable()
## 取りやめられない選び(予兆)。
var _forced := false
var _reader := CardReader.new()


func _init() -> void:
	super()
	wide = WIDE
	add_child(_reader)
	closed.connect(_reader.hide_now)


## 束を見せる。同じ札は1枚にまとめて、枚数を添える。
func open_pile(heading: String, cards: Array) -> void:
	_on_pick = Callable()
	_on_cancel = Callable()
	_forced = false
	_note = ""
	title = COUNT % [heading, cards.size()] if cards.size() != 1 else heading
	_cards.clear()
	_numbers.clear()
	var counts := {}
	for card: CardData in cards:
		counts[card] = int(counts.get(card, 0)) + 1
	_cards = counts.keys()
	_cards.sort_custom(CardLibrary.compare_by_cost)
	for card: CardData in _cards:
		_numbers.append(counts[card])
	rise()


## 束から1枚を選ばせる。`indices` は選べるものの束での位置で、同じ札でも1枚ずつ並べる
## (どの1枚を選んだかを位置で返すため)。やめると `on_cancel` を呼ぶ。
func open_choice(
	heading: String,
	note: String,
	pile: Array,
	indices: Array[int],
	on_pick: Callable,
	on_cancel: Callable,
	side_text := GIVE_UP,
	forced := false
) -> void:
	title = heading
	_note = note
	_on_pick = on_pick
	_on_cancel = on_cancel
	_side = side_text
	_forced = forced
	_numbers = indices.duplicate()
	_cards.clear()
	for index in indices:
		_cards.append(pile[index])
	rise()


func can_leave() -> bool:
	return not (_choosing() and _forced)


func dismiss() -> void:
	if not can_leave():
		return
	var on_cancel := _on_cancel
	_let_go()
	if on_cancel.is_valid():
		on_cancel.call()


func rise() -> void:
	wide = WIDE
	if _is_few(FEW):
		wide = maxf((READ + READ_GAP) * _cards.size() + PAD * 2.0, NARROW)
	super()


func _fill() -> void:
	_reader.hide_now()
	if _choosing():
		hide_close()
		if not _forced:
			set_side(_side, dismiss)
	if not _note.is_empty():
		say(_note)
	if _cards.is_empty():
		say(EMPTY, UiPalette.T_BODY, true)
	elif _is_few(PORTRAIT_FEW if portrait else FEW):
		_lay_few()
	else:
		_lay_many()


func _lay_few() -> void:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", px(READ_GAP))
	body.add_child(row)
	for i in _cards.size():
		var broad := float(px(PORTRAIT_READ if portrait else READ))
		if not _choosing():
			row.add_child(ReadCard.new(_cards[i], broad))
			continue
		var card := PickCard.new(_cards[i], broad)
		card.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		card.pressed.connect(_pick.bind(i))
		row.add_child(card)


func _lay_many() -> void:
	var span := PORTRAIT_COLUMNS if portrait else COLUMNS
	var columns := clampi(_cards.size(), span.x, span.y)
	var grid := CardGrid.new(_cards, columns, room(), GAP, _reader)
	body.add_child(grid)
	if _choosing():
		grid.picked.connect(_pick)
		return
	for i in _cards.size():
		if _numbers[i] > 1:
			grid.mark(i, KINDS % _numbers[i])


func _pick(at: int) -> void:
	var on_pick := _on_pick
	var index := _numbers[at]
	_let_go()
	on_pick.call(index)


func _let_go() -> void:
	_on_pick = Callable()
	_on_cancel = Callable()
	_reader.hide_now()
	close()


func _choosing() -> bool:
	return _on_pick.is_valid()


func _is_few(most: int) -> bool:
	var alone := _cards.size() == 1 and _numbers[0] == 1
	return not _cards.is_empty() and _cards.size() <= most and (_choosing() or alone)
