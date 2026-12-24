class_name StatsDunes
extends Control
## デッキ別の勝率(GameDesign.md 19章「画面」)。1つの構築が1つの砂丘で、高さが勝率。頂に構築の砂時計が立つ。
## 地形の手前の砂の尾根そのものを、勝率から作る(`SandLand.set_crest()`)。1度に5つまで並べ、残りは横へ送る。

## いま出している組が替わった。
signal turned

const POSE := "stats"
## 1度に並べる数(尾根の点の上限から決まる)。
const PER_PAGE := 5
const HALF := 0.5
## 谷は、両隣の低いほうの頂のこの割合の高さ。
const VALLEY := 0.45
const FEW_ALPHA := 0.5
const FOOT := 4.0
const RISE_SECONDS := 0.34
const RISE_STEP := 0.08
const LABEL_SECONDS := 0.16
const DASH := Vector2(9.0, 2.0)
const DASH_STEP := 18.0
const DASH_ALPHA := 0.5
const HALF_LABEL := "50%"
const HOLLOW := Vector2(24.0, 5.5)
const HOLLOW_ALPHA := 0.4
const HOLLOW_LIP := 2.0
## くぼみを頂から下げる量。
const HOLLOW_DROP := 9.0
const LEADING := 1.25
## 横へ送るのに要る指の動き。
const SWIPE := 60.0

var page := 0
var _plan := Plan.new()
var _rows: Array[StatsRecord.Tally] = []
## 器を立てる層(手前の砂の後ろ)。
var _behind: Control
var _half_line := PaintedShape.new(_paint_half_line)
var _stands: Array[PaintedShape] = []
var _labels: Array[PaintedShape] = []
var _hollow := PaintedShape.new(_paint_hollow)
## 砂丘ごとの盛り上がり(0〜1)。
var _grown: Array[float] = []
var _tween: Tween
var _pressed_x := NAN


## 横と縦の座標の組。
class Plan:
	extends RefCounted
	var base := 520.0
	## 勝率100%の砂丘の高さ。
	var full := 300.0
	## 砂丘を並べる範囲の左右と、間隔の下限・上限。
	var span := Vector2(492.0, 1256.0)
	var step := Vector2(148.0, 200.0)
	## 最初の砂丘の手前と最後の砂丘の先の、裾の点(頂からの横の距離と、基準からの高さ)。
	var left_foot := Vector2(180.0, 16.0)
	var right_foot := Vector2(188.0, -10.0)
	var tall := 88.0
	var dash_from := 492.0
	var dash_to := 1256.0
	var half_px := 14
	var name_y := 40.0
	var name_px := 17
	var name_least := 13
	## 隣の名前とのあいだ。
	var name_gap := 8.0
	var touch := Rect2(440.0, 120.0, 840.0, 510.0)


static func _portrait_plan() -> Plan:
	var plan := Plan.new()
	plan.base = 980.0
	plan.full = 320.0
	plan.span = Vector2(18.0, 702.0)
	plan.step = Vector2(137.0, 190.0)
	plan.left_foot = Vector2(286.0, -20.0)
	plan.right_foot = Vector2(286.0, -10.0)
	plan.tall = 92.0
	plan.dash_from = 20.0
	plan.dash_to = 696.0
	plan.half_px = 20
	plan.name_y = 34.0
	plan.name_px = 22
	plan.name_least = 20
	plan.name_gap = 7.0
	plan.touch = Rect2(0.0, 540.0, 720.0, 560.0)
	return plan


func _init(behind: Control) -> void:
	_behind = behind
	behind.add_child(_half_line)
	add_child(_hollow)


func compose(portrait: bool) -> void:
	_finish()
	_plan = _portrait_plan() if portrait else Plan.new()
	position = _plan.touch.position
	size = _plan.touch.size
	_build()


func show_decks(rows: Array[StatsRecord.Tally]) -> void:
	_finish()
	_rows = rows
	page = 0
	_build()
	SandLand.mold(POSE, _crest())


func page_count() -> int:
	return ceili(_rows.size() / float(PER_PAGE))


## 砂丘を平らにしておく(画面を開いたとき)。続けて `rise()` で盛り上げる。
func lie_flat() -> void:
	_finish()
	_grow_all(0.0)
	SandLand.mold(POSE, _crest())
	_follow()


## 左から順に盛り上がる。
func rise(delay: float) -> void:
	_tween = create_tween()
	var seconds := RISE_SECONDS + RISE_STEP * maxi(_grown.size() - 1, 0)
	_tween.tween_interval(delay)
	_tween.tween_method(_step, 0.0, seconds, seconds)


## 次(1)・前(-1)の組へ送る。地形は、画面の移り変わりと同じ動きで横へ流れる。
func turn(way: int) -> void:
	var next := clampi(page + way, 0, maxi(page_count() - 1, 0))
	if next == page:
		return
	_finish()
	page = next
	SoundBank.play(SoundBank.Sfx.SHIFT)
	_build()
	if SandLand.here() == POSE:
		SandLand.travel(POSE, way)
	for item: CanvasItem in _stands + _labels:
		item.modulate.a = 0.0
	_tween = create_tween().set_parallel()
	for item: CanvasItem in _stands + _labels:
		_tween.tween_property(item, "modulate:a", 1.0, LABEL_SECONDS).set_delay(
			SandLand.TRAVEL_SECONDS - LABEL_SECONDS * 0.5
		)
	turned.emit()


## 動きを終えた形にする。
func _finish() -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_tween = null
	_grow_all(1.0)
	for item: CanvasItem in _stands + _labels:
		item.modulate.a = 1.0
	if not _grown.is_empty():
		SandLand.mold(POSE, _crest())
	_follow()


func _build() -> void:
	for item: CanvasItem in _stands + _labels:
		item.hide()
		item.queue_free()
	_stands.clear()
	_labels.clear()
	_grown.clear()
	for row in _shown():
		var stand := PaintedShape.new(_paint_stand.bind(row))
		var label := PaintedShape.new(_paint_label.bind(row))
		_behind.add_child(stand)
		add_child(label)
		_stands.append(stand)
		_labels.append(label)
		_grown.append(1.0)
	for i in _labels.size():
		_labels[i].position = Vector2(_peak(i).x, _plan.base) - position
	_half_line.visible = not _rows.is_empty()
	_half_line.repaint()
	SandLand.set_crest(POSE, _crest())
	_follow()


func _shown() -> Array[StatsRecord.Tally]:
	return _rows.slice(page * PER_PAGE, (page + 1) * PER_PAGE)


func _step(gone: float) -> void:
	for i in _grown.size():
		var along := clampf((gone - RISE_STEP * i) / RISE_SECONDS, 0.0, 1.0)
		_grown[i] = ease(along, 0.35)
		_labels[i].modulate.a = clampf(along * 2.0 - 1.0, 0.0, 1.0)
	SandLand.mold(POSE, _crest())
	_follow()


func _grow_all(amount: float) -> void:
	for i in _grown.size():
		_grown[i] = amount
		_labels[i].modulate.a = amount


func _spacing() -> float:
	var wide := _plan.span.y - _plan.span.x
	return clampf(wide / maxi(_shown().size(), 1), _plan.step.x, _plan.step.y)


## 頂の場所(i 番目)。
func _peak(i: int) -> Vector2:
	var rows := _shown()
	var middle := (_plan.span.x + _plan.span.y) * 0.5
	var x := middle + (i - (rows.size() - 1) * 0.5) * _spacing()
	return Vector2(x, _plan.base - rows[i].rate() * _plan.full * _grown[i])


## 尾根の点。頂と谷を左から順に。
func _crest() -> Array[Vector2]:
	var count := _grown.size()
	var crest: Array[Vector2] = []
	if count == 0:
		crest.append(Vector2(0.0, _plan.base + _plan.left_foot.y))
		crest.append(Vector2(_plan.span.y, _plan.base + _plan.right_foot.y))
		return crest
	var first := _peak(0)
	crest.append(Vector2(first.x - _plan.left_foot.x, _plan.base + _plan.left_foot.y))
	for i in count:
		var peak := _peak(i)
		if i > 0:
			var last: Vector2 = crest.back()
			var low := _plan.base - maxf(last.y, peak.y)
			crest.append(Vector2((last.x + peak.x) * 0.5, _plan.base - low * VALLEY))
		crest.append(peak)
	var end: Vector2 = crest.back()
	crest.append(Vector2(end.x + _plan.right_foot.x, _plan.base + _plan.right_foot.y))
	return crest


## 器を砂丘の頂に合わせる。
func _follow() -> void:
	_hollow.hide()
	for i in _stands.size():
		_stands[i].position = _peak(i) + Vector2(0.0, FOOT)
		if _shown()[i].lead == null:
			_hollow.visible = true
			_hollow.position = _peak(i) + Vector2(0.0, HOLLOW_DROP) - position
			_hollow.modulate.a = _labels[i].modulate.a


func _paint_stand(shape: PaintedShape, row: StatsRecord.Tally) -> void:
	if row.lead == null:
		return
	var tint := Color(Color.WHITE, FEW_ALPHA) if row.is_few() else Color.WHITE
	SandMarks.likeness(shape, Vector2.ZERO, _plan.tall, row.lead, tint)


## 砂丘のふもとの字。原点は頂の真下の、砂の基準の高さ。
func _paint_label(shape: PaintedShape, row: StatsRecord.Tally) -> void:
	var palette := SandPalette.today()
	var alpha := FEW_ALPHA if row.is_few() else 1.0
	var center := HORIZONTAL_ALIGNMENT_CENTER
	var px := _plan.name_px
	var rows := _name_rows()
	var name_px := _name_px()
	var lines := _name_lines(row.name, name_px)
	# 行の少ない名前は下へ寄せて、すぐ下の勝率から離さない。
	var room := _room()
	var at := Vector2(0.0, _plan.name_y)
	at.y += (rows - lines.size()) * name_px * LEADING
	for line in lines:
		SandText.line(shape, line, at, name_px, Color(palette.ink, alpha), center, room)
		at.y += name_px * LEADING
	at.y += px * 0.45
	SandText.line(shape, row.percent(), at, px + 5, Color(palette.ink, alpha), center)
	at.y += px * 1.35
	SandText.line(shape, "%d戦" % row.games, at, px - 2, Color(palette.ink_soft, alpha), center)


## 並んだ名前が2行に収まる大きさ。行の高さを揃えるため、全部を同じ大きさにする。
func _name_px() -> int:
	var px := _plan.name_px
	while px > _plan.name_least and _rows_at(px) > 2:
		px -= 1
	return px


func _name_rows() -> int:
	return _rows_at(_name_px())


func _rows_at(px: int) -> int:
	var most := 1
	for row in _shown():
		most = maxi(most, _name_lines(row.name, px).size())
	return most


func _room() -> float:
	return _spacing() - _plan.name_gap


## 1行に入らない名前は、まず「(プリセット)」の前で折る。
func _name_lines(name: String, px: int) -> PackedStringArray:
	var room := _room()
	var note := name.rfind("(")
	if SandText.width_of(name, px) <= room or note <= 0:
		return SandText.paragraph(name, px, room)
	var lines := SandText.paragraph(name.left(note), px, room)
	lines.append_array(SandText.paragraph(name.substr(note), px, room))
	return lines


## 名前を引けない構築の頂には、器の跡のくぼみだけがある。
func _paint_hollow(shape: PaintedShape) -> void:
	var palette := SandPalette.today()
	var ci := shape.get_canvas_item()
	UiKit.fill(ci, UiKit.ellipse(Vector2.ZERO, HOLLOW), Color(palette.ink_soft, HOLLOW_ALPHA))
	UiKit.fill(ci, UiKit.ellipse(Vector2(0.0, HOLLOW_LIP), HOLLOW * 0.8), palette.sand_mid)


func _paint_half_line(shape: PaintedShape) -> void:
	var palette := SandPalette.today()
	var y := _plan.base - _plan.full * HALF
	var x := _plan.dash_from
	while x + DASH.x <= _plan.dash_to:
		shape.draw_rect(Rect2(Vector2(x, y), DASH), Color(palette.text, DASH_ALPHA))
		x += DASH_STEP
	var at := Vector2(_plan.dash_to, y - _plan.half_px * 0.6)
	SandText.line(shape, HALF_LABEL, at, _plan.half_px, palette.text, HORIZONTAL_ALIGNMENT_RIGHT)


func _gui_input(event: InputEvent) -> void:
	var button := event as InputEventMouseButton
	if button == null or page_count() < 2:
		return
	if button.pressed and button.button_index == MOUSE_BUTTON_WHEEL_DOWN:
		turn(1)
	elif button.pressed and button.button_index == MOUSE_BUTTON_WHEEL_UP:
		turn(-1)
	elif button.button_index != MOUSE_BUTTON_LEFT:
		return
	elif button.pressed:
		_pressed_x = button.position.x
	elif not is_nan(_pressed_x):
		var moved := button.position.x - _pressed_x
		_pressed_x = NAN
		if absf(moved) >= SWIPE:
			turn(-1 if moved > 0.0 else 1)
	accept_event()
