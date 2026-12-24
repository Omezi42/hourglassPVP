class_name CardStatsScreen
extends SandScreen
## 戦績(GameDesign.md 19章「画面」)。空に勝率の日(`StatsSun`)、砂に通算と対局の種類別、
## 砂丘にデッキ別の勝率(`StatsDunes`)。することが無い画面なので、板は無い。

signal back_pressed

const TITLE := "戦績"
const EMPTY := "まだ対局の記録がありません"
const NEXT := "次のデッキ"
const PREVIOUS := "前のデッキ"
const FILL_SECONDS := 0.7

var _record := StatsRecord.new()
var _plan := Plan.new()
var _back := SandWord.make_back(TITLE)
var _next := SandWord.make(NEXT, SandWord.On.NIGHT)
var _previous := SandWord.make(PREVIOUS, SandWord.On.NIGHT)
var _sun := StatsSun.new()
var _dunes: StatsDunes
var _numbers := PaintedShape.new(_paint_numbers)
var _tween: Tween


## 横と縦の座標の組。字の位置は足元の線。
class Plan:
	extends RefCounted
	var back_at := Vector2(56.0, 60.0)
	var back_px := 34
	var next_at := Vector2(1224.0, 54.0)
	var next_px := 20
	var next_gap := 40.0
	var reach := SandWord.REACH
	var empty_at := Vector2(446.0, 304.0)
	var empty_px := 30
	## 通算の3つの数字。間隔は横に並べるか縦に積むか。
	var total_at := Vector2(62.0, 588.0)
	var total_step := Vector2(130.0, 0.0)
	var total_value := 38.0
	var total_px := Vector2i(15, 30)
	var total_on_sand := true
	## 種類別の行。右揃えの列は 対局数・勝率・平均手数。
	var kind_at := Vector2(62.0, 626.0)
	var kind_foot := 690.0
	var kind_step := 31.0
	var kind_px := 16
	var columns: Array[float] = [252.0, 338.0, 418.0]


static func _portrait_plan() -> Plan:
	var plan := Plan.new()
	plan.back_at = Vector2(30.0, 80.0)
	plan.back_px = 44
	plan.next_at = Vector2(688.0, 70.0)
	plan.next_px = 24
	plan.next_gap = 34.0
	plan.reach = Vector2(12.0, 24.0)
	plan.empty_at = Vector2(40.0, 580.0)
	plan.empty_px = 38
	plan.total_at = Vector2(430.0, 224.0)
	plan.total_step = Vector2(0.0, 76.0)
	plan.total_value = 100.0
	plan.total_px = Vector2i(22, 50)
	plan.total_on_sand = false
	plan.kind_at = Vector2(40.0, 1168.0)
	plan.kind_foot = 1258.0
	plan.kind_step = 45.0
	plan.kind_px = 25
	plan.columns = [430.0, 556.0, 680.0]
	return plan


func _init() -> void:
	super(StatsDunes.POSE)
	visible = false
	_dunes = StatsDunes.new(middle)
	for part: CanvasItem in [_sun, _dunes, _numbers, _back, _previous, _next]:
		face.add_child(part)


func _ready() -> void:
	_back.pressed.connect(back_pressed.emit)
	_next.pressed.connect(_dunes.turn.bind(1))
	_previous.pressed.connect(_dunes.turn.bind(-1))
	_dunes.turned.connect(_place_words)
	EscClose.attach(self, back_pressed.emit)
	apply_orientation(ScreenOrientation.is_portrait())


## 開くたびに数え直し、砂丘が左から順に盛り上がる(縦横の切り替えでは動かない)。
func open() -> void:
	show_record(StatsRecord.of(_uid()))


func show_record(record: StatsRecord) -> void:
	_record = record
	_sun.show_rate(_record.total)
	_dunes.show_decks(_record.decks)
	_place_words()
	_numbers.repaint()
	if _record.total.games == 0:
		return
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_tween = create_tween()
	_sun.fill(_tween, SandLand.TRAVEL_SECONDS, FILL_SECONDS)
	_dunes.lie_flat()
	_dunes.rise(SandLand.TRAVEL_SECONDS)


func _uid() -> String:
	if NetSession.client == null or NetSession.client.auth == null:
		return ""
	return NetSession.client.auth.uid


func _compose() -> void:
	if not is_node_ready():
		return
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_plan = _portrait_plan() if portrait else Plan.new()
	_back.place(_plan.back_at, _plan.back_px)
	_sun.compose(portrait)
	_sun.settle()
	_dunes.compose(portrait)
	_place_words()
	_numbers.repaint()


## 5つに収まらないときだけ、横へ送る字を出す。
func _place_words() -> void:
	var right := HORIZONTAL_ALIGNMENT_RIGHT
	var many := _dunes.page_count() > 1
	_next.visible = many
	_previous.visible = many
	_next.place(_plan.next_at, _plan.next_px, right, _plan.reach)
	var left := SandText.width_of(NEXT, _plan.next_px) + _plan.next_gap
	_previous.place(_plan.next_at - Vector2(left, 0.0), _plan.next_px, right, _plan.reach)
	_next.disabled = _dunes.page >= _dunes.page_count() - 1
	_previous.disabled = _dunes.page == 0
	_next.queue_redraw()
	_previous.queue_redraw()


func _paint_numbers(shape: PaintedShape) -> void:
	var palette := SandPalette.today()
	var total := _record.total
	if total.games == 0:
		SandText.title(shape, EMPTY, _plan.empty_at, _plan.empty_px, palette.text, 1.0)
		return
	var on_sand := _plan.total_on_sand
	var strong := palette.ink if on_sand else palette.text
	var soft := palette.ink_soft if on_sand else palette.soft
	var at := _plan.total_at
	for part: Array in [
		["対局", str(total.games), "戦"], ["勝ち", str(total.wins), "勝"], ["平均", total.average(), "手"]
	]:
		var small := _plan.total_px.x
		SandText.line(shape, part[0], at, small, soft)
		var value := at + Vector2(_plan.total_value, small * 0.15)
		value.x += SandText.line(shape, part[1], value, _plan.total_px.y, strong) + small * 0.4
		var end := value.x + SandText.line(shape, part[2], value, small, soft)
		if _plan.total_step.x > 0.0:
			at.x = maxf(at.x + _plan.total_step.x, end + small)
		at.y += _plan.total_step.y
	_paint_kinds(shape, palette)


func _paint_kinds(shape: PaintedShape, palette: SandPalette) -> void:
	var rows := _record.kinds
	var room := (_plan.kind_foot - _plan.kind_at.y) / maxi(rows.size() - 1, 1)
	var right := HORIZONTAL_ALIGNMENT_RIGHT
	var at := _plan.kind_at
	for row in rows:
		SandText.line(shape, row.name, at, _plan.kind_px, palette.ink)
		var cells := ["%d戦" % row.games, row.percent(), "%s手" % row.average()]
		for i in cells.size():
			var cell := Vector2(_plan.columns[i], at.y)
			SandText.line(shape, cells[i], cell, _plan.kind_px, palette.ink, right)
		at.y += minf(_plan.kind_step, room)
