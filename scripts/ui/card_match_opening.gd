class_name CardMatchOpening
extends Control
## 相手が決まってから対局までの場面(GameDesign.md 11章 / Architecture.md 10.24節)。
## 日の前に両者の器が砂から立ち、名前が並び、器が沈んで板と2つの砂丘がせり上がると対局の盤面になる。
##
## 砂の面は盤面(`CardMatchStage`)と同じ姿を下げた所から始める。せり上がりきると下の盤面と同じ絵になるため、
## つなぎ目を見せずにこの場面だけを消せる。
##
## オンライン対戦は、相手のデッキが届くまで自分の器と名前だけを立てて待つ(`wait()`)。待機画面から来たときは、
## 器がもうそこに立っている(`MeetingSpot`)。

## 待っているあいだに「戻る」が押された。
signal left

const LANDSCAPE_POSE := "res://resources/sand_poses/opening.tres"
const PORTRAIT_POSE := "res://resources/sand_poses/opening_portrait.tres"
const WAITING := "対戦相手を待っています"
const LEAVE := "戻る"
const FOE_FRONT := CardMatchStage.FOE_FRONT
const OWN_FRONT := CardMatchStage.OWN_FRONT

const APPEAR_SECONDS := 0.24
const STAND_DELAY := 0.12
const FOE_STAND_DELAY := 0.18
const STAND_SECONDS := 0.42
const TEXT_SECONDS := 0.24
const TEXT_SHIFT := 10.0
## 相手がまだ届かないと言うまでの間。すぐ届くときは何も出さない。
const WAIT_SECONDS := 1.4
## 相手の名前とテーマを読める間。
const READ_SECONDS := 1.0
const SINK_SECONDS := 0.28
const RISE_DELAY := 0.10
const RISE_SECONDS := 0.5
const LEAVE_SECONDS := 0.2

## 待っているあいだ、相手の砂丘と板を自分の砂の下へ隠しておく深さ。
const HIDDEN := 70.0
const MESSAGE_LEADING := 1.45
const PLANK_OUTSIDE := 14.0

const STAND_GRAINS := 70
const RISE_GRAINS := 120
const GRAIN_SIZE := 4.0

var _plan: Plan
var _pose: SandPose
var _sand: SandScene
var _middle: Control
var _plank: PaintedShape
var _figures: Array[HourglassVessel] = []
var _texts: Array[Control] = []
var _grains: SandGrains
## 砂の面を描き終えるまで重ねておくもの。待機画面から続くときは、そこで描いてある地形と器。
var _cover: Control
## 砂の面の、せり上がりきった位置。
var _rest: Array[Vector2] = []
## 0 = 名前を見せているあいだ、1 = 対局の盤面。
var _risen := 0.0
var _then := Callable()
var _own: MeetingPlate.Player
var _waiting := false
## 初めから立っている器の数。0 = 何も無い所から / 1 = 待機画面から / 2 = ルームマッチの部屋から。
var _standing := 0
var _headline: PaintedShape
## 「対戦相手を待っています」と「戻る」。
var _patience: Control
## それが出てくる動き。相手が先に届いたら止める(後から出てきて、相手の名前に重なるため)。
var _patience_in: Tween
var _message := ""
## 砂の面を描き終えるまでは止めておく(1コマ目が長く止まっても、描きかけを見せないため)。
var _tweens: Array[Tween] = []
var _painted := false


## 横と縦の座標の組。字の位置は足元の線。名前の位置は `MeetingPlate` が持つ。
class Plan:
	extends RefCounted
	var pose_path := LANDSCAPE_POSE
	var spot := MeetingSpot.of(false)
	var seats := MeetingPlate.plan(false)
	var message_font := 20
	var leave_at := Vector2(56, 60)
	var leave_font := 26
	var leave_reach := SandWord.REACH


static func _portrait_plan() -> Plan:
	var p := Plan.new()
	p.pose_path = PORTRAIT_POSE
	p.spot = MeetingSpot.of(true)
	p.seats = MeetingPlate.plan(true)
	p.message_font = 23
	p.leave_at = Vector2(30, 80)
	p.leave_font = 34
	p.leave_reach = Vector2(12.0, 22.0)
	return p


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false


func _ready() -> void:
	set_process(false)


## 場面を見せ、盤面になったところで `then` を呼ぶ。
static func enter(screen: Control, then: Callable) -> void:
	var state: MatchState = screen.state
	var foe_side := MatchState.other_side(screen.my_side)
	var foe := _player_of(screen.foe_bar)
	var theme := FoeStanding.theme_of(state.deck[foe_side] + state.hand[foe_side])
	foe.theme = theme["theme"]
	foe.emblem = theme["emblem"]
	if screen._match_kind == CurrencyRules.MatchKind.RANKED:
		foe.standing = str(screen._foe_note.get("tier", ""))
	screen._opening.play(_own_of(screen), foe, then)


## 自分の器と名前だけを立てて、相手のデッキが届くのを待つ。続きは `enter()`。
static func wait(screen: Control) -> void:
	var standing := 0
	if SandLand.here() == MeetingSpot.POSE:
		standing = 2 if screen._match_kind == CurrencyRules.MatchKind.ROOM else 1
	screen._opening.wait_for_foe(_own_of(screen), standing)


## 相手の名前が届いた。もう器が立っている(部屋から来た)なら、待たずに出す。
static func greet(screen: Control) -> void:
	var opening: CardMatchOpening = screen._opening
	if opening.waiting() and opening._standing > 1 and opening._texts.size() == 1:
		opening._name_foe(_player_of(screen.foe_bar))


static func _own_of(screen: Control) -> MeetingPlate.Player:
	var own := _player_of(screen.bar_for(screen.my_side))
	if screen._match_kind == CurrencyRules.MatchKind.RANKED:
		own.standing = FoeStanding.standing_text(
			AccountService.rank_tier(), AccountService.rank_rating()
		)
	return own


static func _player_of(band: MatchInfoBand) -> MeetingPlate.Player:
	var player := MeetingPlate.Player.new()
	player.icon_id = band.icon_id
	player.title = UserProfileLibrary.get_title_display(band.title_id)
	player.name = band.shown_name()
	return player


func playing() -> bool:
	return visible


func waiting() -> bool:
	return _waiting


func play(own: MeetingPlate.Player, foe: MeetingPlate.Player, then: Callable) -> void:
	var at := 0.0
	if not _waiting:
		stop()
		_own = own
		_open(0)
		at = STAND_DELAY
	_waiting = false
	_then = then
	_welcome(foe, at + FOE_STAND_DELAY)


## `standing` は、前の画面から立ったままつながっている器の数。
func wait_for_foe(own: MeetingPlate.Player, standing: int) -> void:
	stop()
	_own = own
	_waiting = true
	_open(standing)


## 相手が来ないまま終わったわけなど、待っているあいだの1行を差し替える。
func say(text: String) -> void:
	_message = text
	if not _waiting:
		return
	_headline.hide()
	_make_patience()
	_patience.modulate.a = 1.0


## 待っているあいだに向きが変わった。
func turn() -> void:
	if not _waiting:
		return
	var own := _own
	var message := _message
	wait_for_foe(own, maxi(_standing, 1))
	if message != WAITING:
		say(message)


func _open(standing: int) -> void:
	_standing = standing
	_message = WAITING
	_painted = false
	_build()
	visible = true
	set_process(true)
	_make_cover(standing > 0 and SandLand.here() == MeetingSpot.POSE)
	var tween := _new_tween()
	tween.tween_property(_cover, "modulate:a", 0.0, APPEAR_SECONDS)
	tween.tween_callback(_cover.hide).set_delay(APPEAR_SECONDS)
	for i in standing:
		_figures[i].position = _plan.spot.foot(i)
	if standing > 0:
		if _cover is SandView:
			# 空と器は下に同じ絵がある。重ねたまま薄れさせると、器が透けて見える。
			tween.tween_callback((_cover as SandView).drop_sky)
		_show_text(tween, 0, 0.0)
	else:
		_stand(tween, 0, STAND_DELAY)
	_headline.visible = standing == 1
	if _waiting:
		_make_patience()
		_patience_in = _new_tween()
		_patience_in.tween_property(_patience, "modulate:a", 1.0, TEXT_SECONDS).set_delay(
			WAIT_SECONDS
		)


func _new_tween() -> Tween:
	var tween := create_tween().set_parallel()
	_tweens.append(tween)
	if not _painted:
		tween.pause()
	return tween


## 途中で打ち切る。続き(`then`)は呼ばない。
func stop() -> void:
	for tween in _tweens:
		if tween.is_valid():
			tween.kill()
	_tweens.clear()
	_waiting = false
	_patience = null
	_headline = null
	_then = Callable()
	visible = false
	set_process(false)
	for child in get_children():
		remove_child(child)
		child.queue_free()
	_figures.clear()
	_texts.clear()
	_rest.clear()
	_sand = null


# --- 組み立て ----------------------------------------------------------


func _build() -> void:
	var layout := CardMatchLayout.current()
	_plan = _portrait_plan() if layout.portrait else Plan.new()
	size = layout.screen_size
	modulate.a = 1.0
	_risen = 0.0
	_pose = (load(_plan.pose_path) as SandPose).duplicate()
	_pose.fronts = (load(layout.pose_path) as SandPose).fronts
	_sand = SandScene.new()
	add_child(_sand)
	_sand.show_pose(_pose, SandPalette.today(), size)
	for front: int in [FOE_FRONT, OWN_FRONT]:
		_rest.append(_sand.front_layer(front).position)
	_middle = Control.new()
	_middle.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_middle.size = size
	_sand.slip_behind_front(_middle, OWN_FRONT)
	for x in _plan.spot.foot_x:
		_figures.append(_make_vessel(x, _middle))
	_make_plank(layout.rail_rect)
	_texts.append(_write(_own, MeetingPlate.Seat.OWN))
	_headline = PaintedShape.new(_plan.spot.write_headline)
	add_child(_headline)
	_grains = SandGrains.new()
	add_child(_grains)
	_place_land()


func _make_cover(land: bool) -> void:
	if land:
		SandLand.settle(MeetingSpot.POSE)
		var view := SandView.new(MeetingSpot.POSE)
		for i in _standing:
			_make_vessel(_plan.spot.foot_x[i], view.middle).position = _plan.spot.foot(i)
		_cover = view
	else:
		var sheet := ColorRect.new()
		sheet.color = SandPalette.today().sky_top
		sheet.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_cover = sheet
	_cover.size = size
	add_child(_cover)
	move_child(_cover, _sand.get_index() + 1)


func _make_vessel(x: float, parent: Control) -> HourglassVessel:
	var vessel := HourglassVessel.new()
	parent.add_child(vessel)
	var height := _plan.spot.height
	vessel.show_form(MeetingSpot.VESSEL, height, height * ScreenOrientation.pixel_scale())
	vessel.pour(MeetingSpot.SAND.x, MeetingSpot.SAND.y)
	vessel.position = Vector2(x, _sunk_y())
	return vessel


func _make_plank(rail: Rect2) -> void:
	_plank = PaintedShape.new(
		func(shape: PaintedShape) -> void:
			var face := Rect2(-PLANK_OUTSIDE, 0.0, rail.size.x + PLANK_OUTSIDE * 2.0, rail.size.y)
			SandSlab.draw_plank(shape.get_canvas_item(), face, SandPalette.today(), MatchRail.LIP)
	)
	_middle.add_child(_plank)


## 相手の名前が出る場所(もう相手が立っているときは上の中央)へ1行と、左上へ「戻る」。
func _make_patience() -> void:
	if _patience != null:
		_patience.queue_free()
	_patience = Control.new()
	_patience.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_patience.modulate.a = 0.0
	add_child(_patience)
	var px := _plan.message_font
	var pitch := px * MESSAGE_LEADING
	var seats := _plan.seats
	var at := Vector2(seats.text_x[1], seats.name_y)
	var align := seats.align[1]
	var room := seats.room
	if _standing > 1:
		at = _plan.spot.headline_at
		align = HORIZONTAL_ALIGNMENT_CENTER
		room = size.x
	var rows := SandText.paragraph(_message, px, room)
	at.y -= pitch * (rows.size() - 1) * 0.5
	var palette := SandPalette.today()
	var color := palette.soft if _message == WAITING else palette.text
	for row in rows:
		var line := SandLine.new()
		line.align = align
		line.room = room
		line.position = at
		line.write([SandLine.piece(row, px, color)])
		_patience.add_child(line)
		at.y += pitch
	var back := SandWord.make_back(LEAVE)
	back.place(_plan.leave_at, _plan.leave_font, HORIZONTAL_ALIGNMENT_LEFT, _plan.leave_reach)
	back.pressed.connect(left.emit)
	_patience.add_child(back)


func _write(player: MeetingPlate.Player, seat: MeetingPlate.Seat) -> Control:
	var plate := MeetingPlate.make(player, seat, _plan.pose_path == PORTRAIT_POSE)
	plate.modulate.a = 0.0
	add_child(plate)
	return plate


# --- 動き --------------------------------------------------------------


## 相手の器が砂から立ち、名前を読めるだけ置いてから、盤面になる。
func _welcome(foe: MeetingPlate.Player, at: float) -> void:
	var named := _texts.size() > 1
	if named:
		_texts.pop_back().queue_free()
	_texts.append(_write(foe, MeetingPlate.Seat.FOE))
	var tween := _new_tween()
	if _patience != null:
		_tweens.erase(_patience_in)
		_patience_in.kill()
		tween.tween_property(_patience, "modulate:a", 0.0, LEAVE_SECONDS)
		_patience.mouse_behavior_recursive = Control.MOUSE_BEHAVIOR_DISABLED
	tween.tween_property(_headline, "modulate:a", 0.0, LEAVE_SECONDS)
	if named:
		_texts[1].modulate.a = 1.0
	elif _standing > 1:
		_show_text(tween, 1, 0.0)
	else:
		_stand(tween, 1, at)
		var met := SoundBank.play.bind(SoundBank.Sfx.FACE_OFF)
		tween.tween_callback(met).set_delay(at + STAND_SECONDS)
	var read_until := at + STAND_SECONDS + TEXT_SECONDS + READ_SECONDS
	for i in _figures.size():
		_sink(tween, i, read_until)
	var rise_at := read_until + RISE_DELAY
	(
		tween
		. tween_property(self, "_risen", 1.0, RISE_SECONDS)
		. set_delay(rise_at)
		. set_ease(Tween.EASE_IN_OUT)
		. set_trans(Tween.TRANS_SINE)
	)
	tween.tween_callback(_puff.bind(size.x * 0.5, size.x * 0.5, RISE_GRAINS)).set_delay(rise_at)
	tween.tween_callback(SoundBank.play.bind(SoundBank.Sfx.BOARD_OPEN)).set_delay(rise_at)
	var done := rise_at + RISE_SECONDS
	tween.tween_callback(_hand_over).set_delay(done)
	tween.tween_property(self, "modulate:a", 0.0, LEAVE_SECONDS).set_delay(done)
	tween.chain().tween_callback(stop)


func _name_foe(foe: MeetingPlate.Player) -> void:
	_texts.append(_write(foe, MeetingPlate.Seat.FOE))
	_show_text(_new_tween(), 1, 0.0)


func _stand(tween: Tween, index: int, at: float) -> void:
	var figure := _figures[index]
	(
		tween
		. tween_property(figure, "position:y", _plan.spot.ground + MeetingSpot.BURY, STAND_SECONDS)
		. set_delay(at)
		. set_ease(Tween.EASE_OUT)
		. set_trans(Tween.TRANS_BACK)
	)
	var width := _plan.spot.height * 0.32
	tween.tween_callback(_puff.bind(figure.position.x, width, STAND_GRAINS)).set_delay(at)
	tween.tween_callback(SoundBank.play.bind(SoundBank.Sfx.STAND)).set_delay(at)
	var ring := SoundBank.play_form.bind(MeetingSpot.VESSEL, MeetingSpot.SAND.x)
	tween.tween_callback(ring).set_delay(at + STAND_SECONDS)
	_show_text(tween, index, at + STAND_SECONDS * 0.7)


func _show_text(tween: Tween, index: int, text_at: float) -> void:
	var text := _texts[index]
	text.position.y = TEXT_SHIFT
	tween.tween_property(text, "modulate:a", 1.0, TEXT_SECONDS).set_delay(text_at)
	(
		tween
		. tween_property(text, "position:y", 0.0, TEXT_SECONDS)
		. set_delay(text_at)
		. set_ease(Tween.EASE_OUT)
		. set_trans(Tween.TRANS_CUBIC)
	)


func _sink(tween: Tween, index: int, at: float) -> void:
	var figure := _figures[index]
	(
		tween
		. tween_property(figure, "position:y", _sunk_y(), SINK_SECONDS)
		. set_delay(at)
		. set_ease(Tween.EASE_IN)
		. set_trans(Tween.TRANS_CUBIC)
	)
	tween.tween_callback(figure.hide).set_delay(at + SINK_SECONDS)
	tween.tween_property(_texts[index], "modulate:a", 0.0, SINK_SECONDS).set_delay(at)


func _sunk_y() -> float:
	return _plan.spot.ground + _plan.spot.height + MeetingSpot.BURY


## 盤面になった。ここから先の入力は、続く画面(マリガン・盤面)へ渡す。
func _hand_over() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var next := _then
	_then = Callable()
	if next.is_valid():
		next.call()


func _puff(x: float, width: float, count: int) -> void:
	var palette := SandPalette.today()
	var colors := [palette.sand_hi, palette.sand_mid, palette.sand_hi.lightened(0.2)]
	var spray := SandGrains.spray(count, colors, Vector2(width, 4.0), Vector2(0.0, -190.0))
	spray.spread = Vector2(130.0, 130.0)
	spray.size = GRAIN_SIZE
	spray.floor_y = _plan.spot.ground + MeetingSpot.BURY
	_grains.burst(Vector2(x, _plan.spot.ground), spray)


## 窓の大きさが変わると砂の面は元の位置へ描き直されるため、位置は毎コマ置き直す。
func _process(_delta: float) -> void:
	_place_land()
	if not _painted and (_sand.painted() or not is_visible_in_tree()):
		_painted = true
		for tween in _tweens:
			tween.play()


func _place_land() -> void:
	var left := 1.0 - _risen
	var own_drop := _plan.spot.ground - _pose.fronts[OWN_FRONT].top
	var foe_drop := _plan.spot.ground + HIDDEN - _pose.fronts[FOE_FRONT].top
	_sand.front_layer(OWN_FRONT).position = _rest[OWN_FRONT] + Vector2(0.0, own_drop * left)
	_sand.front_layer(FOE_FRONT).position = _rest[FOE_FRONT] + Vector2(0.0, foe_drop * left)
	_grains.position.y = own_drop * (left - 1.0)
	var rail_y := CardMatchLayout.current().rail_rect.position.y
	_plank.position.y = lerpf(rail_y, _plan.spot.ground + HIDDEN * 0.5, left)
	if _risen > 0.0:
		var high := Vector2(_pose.disc_at.x, -_pose.disc_radius)
		_sand.move_disc(_pose.disc_at.lerp(high, _risen), _pose.glow * left)
