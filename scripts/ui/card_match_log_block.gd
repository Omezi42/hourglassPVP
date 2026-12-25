class_name CardMatchLogBlock
extends Control
## 対局ログの1ターンぶんの地層(GameDesign.md 9章「結果とログ」)。左にターンと誰の番、中央に「器 → 器」で並べた手、
## 右(縦は左の字の下)に動いたHPの前と後。器の絵は `CardMatchLogCell` が持ち、字と矢印と丸は絵の上へまとめて書く。

const START := "対局開始"
const IDLE := "まだ行動していない"
const ATTACK := "攻撃"
const FLIP_RIGHT := "反転権"
const BASELINE := 0.36
## 1つぶんの幅の下限(器の高さに対する比)。反転した器は両脇の丸のぶん広い。
const VESSEL_ROOM := 0.9
const FLIPPED_ROOM := 1.16
const MARK_ROOM := 0.8
## 丸と印の中心の高さ・HPの丸の半径・反転権の印の半径(器の高さに対する比)。
const MARK_LIFT := 0.42
const DISC_RADIUS := 0.29
const DISC_FONT := 1.2
const TURN_RADIUS := 0.25
const HEAL_DARKEN := 0.45
## 決着の字の大きさと、その下の1行までの高さ(器の高さに対する比)。
const HEADING_PX := 30
const HEADING_LIFT := 0.26
const REASON_DROP := 0.14
## 矢印。高さは器の高さに対する比、ほかは横の長さ。
const ARROW_AT := 0.58
const ARROW_INSET := 9.0
const ARROW_HEAD := 7.0
const ARROW_NECK := 1.5
const ARROW_TAIL := 2.2
const ARROW_NOTCH := 3.0
const ARROW_LIFT := 12.0
const ARROW_ALPHA := 0.85
## 反転権の、向かい合って回る2本の矢印。
const TURN_LINE := 3.0
const TURN_FROM := 0.35
const TURN_SWEEP := 2.39
const TURN_AHEAD := 0.18
const TURN_HEAD := 5.6
const TURN_STEPS := 20
## 前と後の字のあき。
const HP_GAP := 7.0
const HP_DROP := 28.0
const HP_BELOW_GAP := 6.0

var cells: Array[CardMatchLogCell] = []
var _turn: CardMatchLogMoves.Turn
var _names: Dictionary
var _order: Array
var _look: CardMatchLogLook
var _strata: SandStrata
var _warm := false
var _flipped := false
var _latest := false
## 並べた結果。{at: Rect2, cell} か {at: Rect2, attack} (矢印)。
var _items: Array[Dictionary] = []
var _x := 0.0
var _line := 0


## `order` は明るい砂の側を先頭にした両側。`latest` はいまのターンか。`room` は少なくとも埋める高さ。
func _init(
	turn: CardMatchLogMoves.Turn,
	names: Dictionary,
	order: Array,
	look: CardMatchLogLook,
	strata: SandStrata,
	latest: bool,
	room: float
) -> void:
	_turn = turn
	_names = names
	_order = order
	_look = look
	_strata = strata
	_latest = latest
	_warm = turn.side == order[0]
	# 同じ側の番は1つおきに来るので、2つに1つを左右に返して尾根をずらす。
	_flipped = turn.number / 2 % 2 == 1
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	for move in turn.moves:
		_place(move)
	size = Vector2(look.screen.x, maxf(_height(), room))
	for item in _items:
		if item.has("cell") and item["cell"].kind == CardMatchLogMoves.Kind.VESSEL:
			_stand(item)
	add_child(PaintedShape.new(_write))


func _draw() -> void:
	_strata.lay(self, size.y, _warm, _flipped)


func _height() -> float:
	var rows := _look.idle
	if not _items.is_empty():
		rows = (_line + 1) * (_look.row() + _look.row_gap) - _look.row_gap
	return _look.pad_top + rows + _look.pad_bottom


func _stand(item: Dictionary) -> void:
	var made := CardMatchLogCell.new(
		item["cell"], _look, item["at"], _strata, size.y, _warm, _flipped
	)
	cells.append(made)
	add_child(made)


# --- 並べる ---------------------------------------------------------------


## 起きた順に左から。1手は分けずに次の段へ送り、1段に収まらない1手だけ矢印から先を次の段の頭へ送る。
func _place(move: CardMatchLogMoves.Move) -> void:
	var room := _look.flow_to - _look.flow_from
	var whole := _room_of(move)
	if _x > 0.0 and _x + whole > room:
		_wrap(0.0)
	_place_cells(move.near)
	if not move.far.is_empty():
		if whole > room and not move.near.is_empty():
			_wrap(0.0)
		_add({"attack": move.attack}, _look.arrow)
		_place_cells(move.far)
	_x += _look.move_gap


func _place_cells(side: Array[CardMatchLogMoves.Cell]) -> void:
	var from := _x
	for i in side.size():
		var wide := _wide(side[i])
		if i > 0:
			_x += _look.cell_gap
			if _x + wide > _look.flow_to - _look.flow_from:
				_wrap(from)
		_add({"cell": side[i]}, wide)


func _wrap(x: float) -> void:
	_x = x
	_line += 1


func _add(item: Dictionary, wide: float) -> void:
	var top := _look.pad_top + _line * (_look.row() + _look.row_gap)
	item["at"] = Rect2(_look.flow_from + _x, top, wide, _look.row())
	_items.append(item)
	_x += wide


func _room_of(move: CardMatchLogMoves.Move) -> float:
	var total := 0.0 if move.far.is_empty() else _look.arrow
	for side in [move.near, move.far]:
		for i in side.size():
			total += _wide(side[i]) + (_look.cell_gap if i > 0 else 0.0)
	return total


func _wide(cell: CardMatchLogMoves.Cell) -> float:
	match cell.kind:
		CardMatchLogMoves.Kind.WORDS:
			var heading := SandText.title_width(cell.heading, _heading_px())
			return maxf(heading, SandText.width_of(cell.reason, _look.name_px))
		CardMatchLogMoves.Kind.PLAYER, CardMatchLogMoves.Kind.FLIP_RIGHT:
			var name_room := SandText.width_of(_name_of(cell), _look.name_px)
			return maxf(name_room, _look.vessel * MARK_ROOM)
	var words := SandText.width_of(_name_of(cell), _look.name_px)
	words = maxf(words, SandText.width_of(cell.note, _look.note_px))
	return maxf(words, _look.vessel * (FLIPPED_ROOM if cell.flipped else VESSEL_ROOM))


func _name_of(cell: CardMatchLogMoves.Cell) -> String:
	match cell.kind:
		CardMatchLogMoves.Kind.PLAYER:
			return _names.get(cell.side, "")
		CardMatchLogMoves.Kind.FLIP_RIGHT:
			return FLIP_RIGHT
	return cell.card.display_name


func _heading_px() -> int:
	return int(HEADING_PX * _look.grow)


# --- 描く -----------------------------------------------------------------


func _strong() -> Color:
	var palette := SandPalette.today()
	return palette.ink if _warm else palette.text


func _soft() -> Color:
	var palette := SandPalette.today()
	return palette.ink_soft if _warm else palette.soft


func _write(shape: PaintedShape) -> void:
	var whose := START
	if _turn.number > 0:
		whose = "%sの番" % _names.get(_turn.side, "")
		var at := Vector2(_look.left, _look.number_base)
		SandText.line(shape, "ターン%d" % _turn.number, at, _look.number_px, _soft())
	var whose_at := Vector2(_look.left, _look.whose_base)
	SandText.line(shape, whose, whose_at, _look.whose_px, _strong())
	_write_hp(shape)
	if _items.is_empty() and _latest:
		var middle := _look.pad_top + _look.idle * 0.5 + _look.name_px * BASELINE
		var at := Vector2(_look.flow_from, middle)
		SandText.line(shape, IDLE, at, _look.name_px, _soft())
	for item in _items:
		if item.has("cell"):
			_write_cell(shape, item["cell"], item["at"])
		else:
			_write_arrow(shape, item["at"], item["attack"])


## 動いた側だけ、前と後を並べる。
func _write_hp(shape: PaintedShape) -> void:
	var y := _look.before_base
	for side: int in _order:
		var moved: Vector2i = _turn.hp.get(side, Vector2i.ZERO)
		if moved.x == moved.y:
			continue
		var after := str(moved.y)
		if _look.hp_below:
			var words := "%s %d →" % [_names[side], moved.x]
			var next := _look.left + SandText.width_of(words, _look.before_px) + HP_BELOW_GAP
			SandText.line(shape, words, Vector2(_look.left, y), _look.before_px, _soft())
			SandText.line(shape, after, Vector2(next, y), _look.after_px, _strong())
		else:
			var end := HORIZONTAL_ALIGNMENT_RIGHT
			var low := y + HP_DROP
			var x := _look.right - SandText.width_of(after, _look.after_px) - HP_GAP
			SandText.line(
				shape, _names[side], Vector2(_look.right, y), _look.before_px, _soft(), end
			)
			SandText.line(shape, "%d →" % moved.x, Vector2(x, low), _look.before_px, _soft(), end)
			SandText.line(shape, after, Vector2(_look.right, low), _look.after_px, _strong(), end)
		y += _look.hp_step


func _write_cell(shape: PaintedShape, cell: CardMatchLogMoves.Cell, at: Rect2) -> void:
	var foot := Vector2(at.get_center().x, at.position.y + _look.vessel)
	if cell.kind == CardMatchLogMoves.Kind.WORDS:
		var up := Vector2(at.position.x, foot.y - _look.vessel * HEADING_LIFT)
		SandText.title(shape, cell.heading, up, _heading_px(), _strong())
		var down := Vector2(at.position.x, foot.y + _look.vessel * REASON_DROP)
		SandText.line(shape, cell.reason, down, _look.name_px, _soft())
		return
	var mark := foot - Vector2(0.0, _look.vessel * MARK_LIFT)
	match cell.kind:
		CardMatchLogMoves.Kind.PLAYER:
			_draw_amount(shape, mark, cell.amount)
		CardMatchLogMoves.Kind.FLIP_RIGHT:
			_draw_turn(shape, mark)
	var middle := HORIZONTAL_ALIGNMENT_CENTER
	foot.y += _look.name_px * CardMatchLogCell.LEADING
	SandText.line(shape, _name_of(cell), foot, _look.name_px, _strong(), middle)
	foot.y += _look.note_px * CardMatchLogCell.LEADING
	SandText.line(shape, cell.note, foot, _look.note_px, _soft(), middle)


func _draw_amount(shape: PaintedShape, at: Vector2, amount: int) -> void:
	var radius := _look.vessel * DISC_RADIUS
	var color := SandPalette.health if amount <= 0 else SandPalette.good.darkened(HEAL_DARKEN)
	SandMarks.disc(shape, at, radius, color, SandPalette.today().plate_low)
	var mark := "" if amount == 0 else ("−" if amount < 0 else "+")
	var px := int(radius * DISC_FONT)
	var foot := at + Vector2(0.0, px * BASELINE)
	SandText.line(
		shape, mark + str(absi(amount)), foot, px, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER
	)


func _write_arrow(shape: PaintedShape, at: Rect2, attack: bool) -> void:
	var ci := shape.get_canvas_item()
	var palette := SandPalette.today()
	var color := Color(palette.ink if _warm else palette.accent, ARROW_ALPHA)
	var grow := _look.grow
	var y := at.position.y + _look.vessel * ARROW_AT
	var tail := Vector2(at.position.x + ARROW_INSET, y)
	var tip := Vector2(at.end.x - ARROW_INSET, y)
	var head := ARROW_HEAD * grow
	var neck := tip - Vector2(head * ARROW_NECK, 0.0)
	var thick := Vector2(0.0, ARROW_TAIL * grow)
	UiKit.fill(ci, PackedVector2Array([tail, neck - thick, neck + thick]), color)
	var wing := Vector2(-ARROW_NOTCH, head)
	UiKit.fill(ci, PackedVector2Array([neck + Vector2(wing.x, -wing.y), tip, neck]), color)
	UiKit.fill(ci, PackedVector2Array([neck, tip, neck + wing]), color)
	if not attack:
		return
	var foot := Vector2((tail.x + tip.x) * 0.5, y - ARROW_LIFT * grow)
	SandText.line(shape, ATTACK, foot, _look.note_px, _soft(), HORIZONTAL_ALIGNMENT_CENTER)


func _draw_turn(shape: PaintedShape, at: Vector2) -> void:
	var ci := shape.get_canvas_item()
	var radius := _look.vessel * TURN_RADIUS
	var half := TURN_HEAD * _look.grow
	for i in 2:
		var from := PI * i + TURN_FROM
		var to := from + TURN_SWEEP
		ShapePaint.arc(
			ci, at, radius, from, to, TURN_STEPS, _strong(), TURN_LINE * _look.grow, true
		)
		var out := Vector2.from_angle(to)
		var ahead := out.orthogonal()
		var tip := at + Vector2.from_angle(to + TURN_AHEAD) * radius
		if ahead.dot(tip - at - out * radius) < 0.0:
			ahead = -ahead
		var back := tip - ahead * half * 0.5
		var points := PackedVector2Array([tip + ahead * half, back + out * half, back - out * half])
		UiKit.fill(ci, points, _strong())
