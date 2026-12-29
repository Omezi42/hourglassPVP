class_name RoomLobby
extends RoomPart
## ルームマッチ画面の部屋の中(GameDesign.md 11章)。自分と相手の席に器が立ち、上にコードを出す。
## 部屋を作った側は板の上に立って「対局を開始」を持ち、参加した側はもう対局の前の場面と同じ場所(`MeetingSpot`)に立つ。

signal start_pressed
signal leave_pressed
signal copy_pressed
signal deck_pressed

const START := "対局を開始"
const START_NOTE := "開始しています"
const CLOSE := "部屋を閉じる"
const EXIT := "退出する"
const COPY := "コピーする"
const CODE := "ルームコード"
const CHANGE_DECK := "デッキを変更"
const EMPTY_SEAT := "相手の参加を待っています"
const WAIT_START := "ホストの開始を待っています"
const TIME := "持ち時間"
const TIME_TEXTS := {true: "1手番60秒", false: "なし"}
const VERSUS := "VS"
const DOTS := "..."
const REACH := Vector2(12.0, 26.0)
const EMPTY_ALPHA := 0.35
const RING := 2.0
const RING_DASHES := 14
const RING_FILL := 0.55
const ARC_POINTS := 6
const DROP := 110.0
const DROP_SECONDS := 0.26
const PUFF_GRAINS := 46
const PUFF_LIFT := Vector2(0.0, -120.0)
const PUFF_SPREAD := Vector2(110.0, 90.0)
const PUFF_SIZE := 3.5

var code := ""
var is_host := true
var time_limit := true
var own := MeetingPlate.Player.new()
## 相手。まだ席に着いていなければ null。
var foe: MeetingPlate.Player
var starting := false
var can_change_deck := true
## 「対局を開始」に添える1行(開始できなかったわけ)。
var trouble := ""
var foe_vessel := WaitingVessel.new()
var _dots := 0
var _plan := Plan.new()
var _seats := MeetingPlate.Plan.new()
var _plates := Control.new()
var _tiles := CodeTiles.new()
var _start := SinkSlab.sinking(START)
var _close := SinkSlab.sinking(CLOSE, SandSlab.Kind.SIDE)
var _exit := SandWord.make(EXIT, SandWord.On.SAND)
var _copy := SandWord.make(COPY, SandWord.On.NIGHT)
var _deck := SandWord.make(CHANGE_DECK, SandWord.On.NIGHT)
var _words := PaintedShape.new(_paint)
var _grains := SandGrains.new()
var _drop: Tween


## 横と縦の座標の組。字の位置は足元の線。[0] が部屋を作った側、[1] が参加した側。
class Plan:
	extends RefCounted
	var tiles: Array[Rect2] = [Rect2(486.0, 26.0, 308.0, 80.0), Rect2(520.0, 22.0, 240.0, 60.0)]
	var code_gap := 22.0
	var code_px := 20
	var start := Rect2(44.0, 500.0, 900.0, 98.0)
	var start_px := 52
	var note_px := 18
	var close := Rect2(958.0, 500.0, 278.0, 98.0)
	var close_px := 23
	var exit_at := Vector2(1224.0, 668.0)
	var exit_px := 20
	var foot_y := 495.0
	var tall := 292.0
	var deck_drop := 40.0
	var deck_px := 18
	var versus_at := Vector2(640.0, 348.0)
	var versus_px := 58
	var time_at := Vector2(56.0, 668.0)
	var time_px := Vector2i(17, 22)
	var status_at := Vector2(640.0, 668.0)
	var status_px := 24


static func _portrait_plan() -> Plan:
	var plan := Plan.new()
	# 縦のコードは、手の届く手前の砂へ大きく置く。
	plan.tiles = [Rect2(196.0, 1036.0, 330.0, 82.0), Rect2(196.0, 1060.0, 272.0, 68.0)]
	plan.code_px = 24
	plan.start = Rect2(24.0, 872.0, 672.0, 128.0)
	plan.note_px = 23
	plan.close = Rect2()
	plan.exit_at = Vector2(684.0, 1206.0)
	plan.exit_px = 27
	plan.foot_y = 867.0
	plan.tall = 372.0
	plan.deck_drop = 46.0
	plan.deck_px = 24
	plan.versus_at = Vector2(360.0, 720.0)
	plan.time_at = Vector2(36.0, 1206.0)
	plan.time_px = Vector2i(22, 28)
	plan.status_at = Vector2(360.0, 1006.0)
	plan.status_px = 28
	return plan


func _init() -> void:
	super()
	_plates.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for part: CanvasItem in [_plates, _words, _tiles, _exit, _copy, _deck, _grains]:
		add_child(part)
	planks.add_child(_start)
	planks.add_child(_close)
	_start.note_is_reason = true


func _ready() -> void:
	_start.pressed.connect(start_pressed.emit)
	_close.pressed.connect(leave_pressed.emit)
	_exit.pressed.connect(leave_pressed.emit)
	_copy.pressed.connect(copy_pressed.emit)
	_deck.pressed.connect(deck_pressed.emit)


## 板に押された砂を受け取る。
func sink_into(p_sand: PlankSand) -> void:
	sand = p_sand
	_start.sand = sand
	_close.sand = sand


## 「対局を開始」の上の、`seat` の所に器を乗せる。
func carry(vessel: WaitingVessel, seat: MeetingPlate.Seat) -> void:
	vessel.ride(_start, foot(seat).x)


func compose(to_portrait: bool) -> void:
	portrait = to_portrait
	_plan = _portrait_plan() if portrait else Plan.new()
	_seats = MeetingPlate.plan(portrait)
	var zoom := HomeLayout.of(portrait).press_zoom()
	_start.font_size = _plan.start_px
	_start.lay_at(_plan.start, zoom)
	_start.note_font = _plan.note_px
	_start.note_below = portrait
	if not portrait:
		_close.font_size = _plan.close_px
		_close.lay_at(_plan.close, zoom)
	carry(foe_vessel, MeetingPlate.Seat.FOE)
	_place_top()
	var reach := REACH if portrait else SandWord.REACH
	_exit.place(_plan.exit_at, _plan.exit_px, HORIZONTAL_ALIGNMENT_RIGHT, reach)
	var deck_at := Vector2(_seats.text_x[0], _seats.note_y + _plan.deck_drop)
	_deck.place(deck_at, _plan.deck_px, _seats.align[0], reach)
	refresh()


## コードの穴と「コピーする」。部屋を作った側では大きく出す。
func _place_top() -> void:
	var area := _plan.tiles[0 if is_host else 1]
	_tiles.position = area.position
	_tiles.size = area.size
	_tiles.queue_redraw()
	var line := area.get_center().y + _plan.code_px * SandWord.BASELINE
	var reach := REACH if portrait else SandWord.REACH
	var at := Vector2(area.end.x + _plan.code_gap, line)
	_copy.on = SandWord.On.SAND if portrait else SandWord.On.NIGHT
	_copy.place(at, _plan.code_px, HORIZONTAL_ALIGNMENT_LEFT, reach)


## `seat` の器の足元と高さ。
func foot(seat: MeetingPlate.Seat) -> Vector2:
	var spot := MeetingSpot.of(portrait)
	return Vector2(spot.foot(seat).x, _plan.foot_y) if is_host else spot.foot(seat)


func tall() -> float:
	return _plan.tall if is_host else MeetingSpot.of(portrait).height


## いまの値に合わせて、押せるものと字を出し直す。
func refresh() -> void:
	_place_top()
	_tiles.code = code
	_copy.visible = is_host
	_start.visible = is_host
	_close.visible = is_host and not portrait
	_exit.visible = not _close.visible
	_exit.label = CLOSE if is_host else EXIT
	_start.disabled = foe == null or starting
	_close.disabled = starting
	_exit.disabled = starting
	_deck.disabled = starting or not can_change_deck
	for old in _plates.get_children():
		old.queue_free()
	_plates.add_child(MeetingPlate.make(own, MeetingPlate.Seat.OWN, portrait))
	if foe != null:
		_plates.add_child(MeetingPlate.make(foe, MeetingPlate.Seat.FOE, portrait))
	tick(_dots)


## 待っているしるしの点を進める。
func tick(dots: int) -> void:
	_dots = dots
	_start.note = (START_NOTE + DOTS.left(dots)) if starting else trouble
	_start.queue_redraw()
	_words.repaint()


## 相手の器を席に置く。上から降りて、砂を散らして着く。
func seat_foe(at_once: bool) -> void:
	var at := foot(MeetingPlate.Seat.FOE)
	if _drop != null and _drop.is_valid():
		_drop.kill()
	foe_vessel.visible = true
	foe_vessel.modulate.a = 1.0
	foe_vessel.stand(at, tall(), MeetingSpot.of(portrait).height)
	foe_vessel.hold(MeetingSpot.SAND)
	if at_once:
		return
	foe_vessel.modulate.a = 0.0
	foe_vessel.position.y = at.y - DROP
	_drop = create_tween().set_parallel()
	_drop.tween_property(foe_vessel, "modulate:a", 1.0, DROP_SECONDS * 0.5)
	(
		_drop
		. tween_property(foe_vessel, "position:y", at.y, DROP_SECONDS)
		. set_ease(Tween.EASE_IN)
		. set_trans(Tween.TRANS_QUAD)
	)
	_drop.chain().tween_callback(_land.bind(at))


func _land(at: Vector2) -> void:
	SoundBank.play(SoundBank.Sfx.FOE_SEATED)
	_start.take_weight(at.x)
	var palette := SandPalette.today()
	var colors := [palette.sand_hi, palette.sand_mid]
	var spray := SandGrains.spray(PUFF_GRAINS, colors, Vector2(tall() * 0.3, 4.0), PUFF_LIFT)
	spray.spread = PUFF_SPREAD
	spray.size = PUFF_SIZE
	spray.floor_y = at.y
	_grains.burst(at, spray)


func _paint(shape: PaintedShape) -> void:
	var palette := SandPalette.today()
	var left := HORIZONTAL_ALIGNMENT_LEFT
	var right := HORIZONTAL_ALIGNMENT_RIGHT
	var middle := HORIZONTAL_ALIGNMENT_CENTER
	var area := _plan.tiles[0 if is_host else 1]
	var line := area.get_center().y + _plan.code_px * SandWord.BASELINE
	var at := Vector2(area.position.x - _plan.code_gap, line)
	var quiet := palette.ink_soft if portrait else palette.soft
	SandText.line(shape, CODE, at, _plan.code_px, quiet, right)
	var versus := Color(palette.plate_low, 1.0 if foe != null else EMPTY_ALPHA)
	SandText.title(shape, VERSUS, _plan.versus_at, _plan.versus_px, versus, 2.0, middle)
	at = _plan.time_at
	at.x += SandText.line(shape, TIME, at, _plan.time_px.x, palette.ink_soft) + _plan.time_px.x
	SandText.line(shape, TIME_TEXTS[time_limit], at, _plan.time_px.y, palette.ink, left)
	if foe == null:
		_paint_empty_seat(shape, palette)
	if not is_host:
		_waiting_line(shape, WAIT_START, _plan.status_at, _plan.status_px, palette.ink, middle)


## 空いた席。人の印の場所は点線の輪だけにする。
func _paint_empty_seat(shape: PaintedShape, palette: SandPalette) -> void:
	var foe_seat := MeetingPlate.Seat.FOE
	var center := _seats.icon_at[foe_seat]
	var color := Color(palette.soft, EMPTY_ALPHA * 2.0)
	var step := TAU / RING_DASHES
	for i in RING_DASHES:
		var from := step * i
		var to := from + step * RING_FILL
		ShapePaint.arc(
			shape.get_canvas_item(),
			center,
			_seats.icon_radius,
			from,
			to,
			ARC_POINTS,
			color,
			RING,
			true
		)
	var at := Vector2(_seats.text_x[foe_seat], _seats.name_y - _seats.note_font * 0.5)
	_waiting_line(
		shape, EMPTY_SEAT, at, _seats.note_font, palette.text, _seats.align[foe_seat], _seats.room
	)


## 点の数が変わっても字が動かないよう、点が3つのときの幅で置く。
func _waiting_line(
	shape: PaintedShape,
	text: String,
	at: Vector2,
	px: int,
	color: Color,
	align: HorizontalAlignment,
	room := INF
) -> void:
	var fitted := SandText.fit(text + DOTS, px, room)
	var broad := SandText.width_of(text + DOTS, fitted)
	if align == HORIZONTAL_ALIGNMENT_RIGHT:
		at.x -= broad
	elif align == HORIZONTAL_ALIGNMENT_CENTER:
		at.x -= broad * 0.5
	SandText.line(shape, text + DOTS.left(_dots), at, fitted, color)
