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
const ICON_RIM := 2.0
const EMBLEM_RATIO := 1.5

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
var _own: Player
var _waiting := false
var _headline: PaintedShape
## 「対戦相手を待っています」と「戻る」。
var _patience: Control
var _message := ""
## 砂の面を描き終えるまでは止めておく(1コマ目が長く止まっても、描きかけを見せないため)。
var _tweens: Array[Tween] = []
var _painted := false


## 片方のプレイヤーについて出すこと。空の欄は出さない。
class Player:
	extends RefCounted
	var icon_id := ""
	var title := ""
	var name := ""
	## 段位(ランクマッチだけ)。
	var standing := ""
	var theme := ""
	var emblem: Texture2D


## 横と縦の座標の組。字の位置は足元の線。[0] が自分、[1] が相手。
class Plan:
	extends RefCounted
	var pose_path := LANDSCAPE_POSE
	var spot := MeetingSpot.of(false)
	var foe_x := 840.0
	var align: Array[HorizontalAlignment] = [HORIZONTAL_ALIGNMENT_LEFT, HORIZONTAL_ALIGNMENT_RIGHT]
	var icon_at: Array[Vector2] = [Vector2(84, 166), Vector2(1196, 166)]
	var icon_radius := 36.0
	var text_x: Array[float] = [138.0, 1142.0]
	var title_y := 142.0
	var title_font := 17
	var name_y := 188.0
	var name_font := 42
	var note_y := 222.0
	var note_font := 20
	var note_pitch := 34.0
	var room := 380.0
	var message_font := 20
	var leave_at := Vector2(56, 60)
	var leave_font := 26
	var leave_reach := SandWord.REACH


static func _portrait_plan() -> Plan:
	var p := Plan.new()
	p.pose_path = PORTRAIT_POSE
	p.spot = MeetingSpot.of(true)
	p.foe_x = 530.0
	p.align = [HORIZONTAL_ALIGNMENT_CENTER, HORIZONTAL_ALIGNMENT_CENTER]
	p.icon_at = [Vector2(190, 216), Vector2(530, 216)]
	p.icon_radius = 46.0
	p.text_x = [190.0, 530.0]
	p.title_y = 302.0
	p.title_font = 22
	p.name_y = 350.0
	p.name_font = 40
	p.note_y = 390.0
	p.note_font = 25
	p.note_pitch = 40.0
	p.room = 316.0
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
	screen._opening.wait_for_foe(_own_of(screen), SandLand.here() == MeetingSpot.POSE)


static func _own_of(screen: Control) -> Player:
	var own := _player_of(screen.bar_for(screen.my_side))
	if screen._match_kind == CurrencyRules.MatchKind.RANKED:
		own.standing = FoeStanding.standing_text(
			AccountService.rank_tier(), AccountService.rank_rating()
		)
	return own


static func _player_of(band: MatchInfoBand) -> Player:
	var player := Player.new()
	player.icon_id = band.icon_id
	player.title = UserProfileLibrary.get_title_display(band.title_id)
	player.name = band.shown_name()
	return player


func playing() -> bool:
	return visible


func waiting() -> bool:
	return _waiting


func play(own: Player, foe: Player, then: Callable) -> void:
	var at := 0.0
	if not _waiting:
		stop()
		_own = own
		_open(false)
		SoundBank.play(SoundBank.Sfx.MATCH_START)
		at = STAND_DELAY
	_waiting = false
	_then = then
	_welcome(foe, at + FOE_STAND_DELAY)


## `standing` なら、待機画面から器が立ったままつながっている。
func wait_for_foe(own: Player, standing: bool) -> void:
	stop()
	_own = own
	_waiting = true
	_open(standing)
	if not standing:
		SoundBank.play(SoundBank.Sfx.MATCH_START)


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
	wait_for_foe(own, true)
	if message != WAITING:
		say(message)


func _open(standing: bool) -> void:
	_message = WAITING
	_painted = false
	_build()
	visible = true
	set_process(true)
	_make_cover(standing and SandLand.here() == MeetingSpot.POSE)
	var tween := _new_tween()
	tween.tween_property(_cover, "modulate:a", 0.0, APPEAR_SECONDS)
	tween.tween_callback(_cover.hide).set_delay(APPEAR_SECONDS)
	if standing:
		_figures[0].position = _plan.spot.foot()
		if _cover is SandView:
			# 空と器は下に同じ絵がある。重ねたまま薄れさせると、器が透けて見える。
			tween.tween_callback((_cover as SandView).drop_sky)
		_show_text(tween, 0, 0.0)
	else:
		_stand(tween, 0, STAND_DELAY)
	_headline.visible = standing
	if _waiting:
		_make_patience()
		tween.tween_property(_patience, "modulate:a", 1.0, TEXT_SECONDS).set_delay(WAIT_SECONDS)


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
	for x: float in [_plan.spot.foot_x, _plan.foe_x]:
		_figures.append(_make_vessel(x, _middle))
	_make_plank(layout.rail_rect)
	_texts.append(_write(_own, 0))
	_headline = PaintedShape.new(_plan.spot.write_headline)
	add_child(_headline)
	_grains = SandGrains.new()
	add_child(_grains)
	_place_land()


func _make_cover(land: bool) -> void:
	if land:
		SandLand.settle(MeetingSpot.POSE)
		var view := SandView.new(MeetingSpot.POSE)
		_make_vessel(_plan.spot.foot_x, view.middle).position = _plan.spot.foot()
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


## 相手の名前が出る場所へ1行と、左上へ「戻る」。
func _make_patience() -> void:
	if _patience != null:
		_patience.queue_free()
	_patience = Control.new()
	_patience.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_patience.modulate.a = 0.0
	add_child(_patience)
	var px := _plan.message_font
	var pitch := px * MESSAGE_LEADING
	var rows := SandText.paragraph(_message, px, _plan.room)
	var y := _plan.name_y - pitch * (rows.size() - 1) * 0.5
	var palette := SandPalette.today()
	var color := palette.soft if _message == WAITING else palette.text
	for row in rows:
		_line(_patience, [SandLine.piece(row, px, color)], _plan.text_x[1], y, 1)
		y += pitch
	var back := SandWord.make_back(LEAVE)
	back.place(_plan.leave_at, _plan.leave_font, HORIZONTAL_ALIGNMENT_LEFT, _plan.leave_reach)
	back.pressed.connect(left.emit)
	_patience.add_child(back)


func _write(player: Player, index: int) -> Control:
	var p := _plan
	var palette := SandPalette.today()
	var block := Control.new()
	block.mouse_filter = Control.MOUSE_FILTER_IGNORE
	block.modulate.a = 0.0
	add_child(block)
	block.add_child(_make_icon(player.icon_id, p.icon_at[index]))
	var x := p.text_x[index]
	_line(block, [SandLine.piece(player.title, p.title_font, palette.soft)], x, p.title_y, index)
	_line(block, [SandLine.piece(player.name, p.name_font, palette.text)], x, p.name_y, index)
	var y := p.note_y
	if not player.standing.is_empty():
		_line(block, [SandLine.piece(player.standing, p.note_font, palette.accent)], x, y, index)
		y += p.note_pitch
	if not player.theme.is_empty():
		_write_theme(block, player, x, y, index)
	return block


func _line(
	parent: Control, pieces: Array[SandLine.Piece], x: float, y: float, index: int
) -> SandLine:
	var line := SandLine.new()
	line.align = _plan.align[index]
	line.room = _plan.room
	line.position = Vector2(x, y)
	line.write(pieces)
	parent.add_child(line)
	return line


## テーマの紋章と名前。紋章は名前の左へ、2つで1つの並びとして揃える。
func _write_theme(parent: Control, player: Player, x: float, y: float, index: int) -> void:
	var px := _plan.note_font
	var palette := SandPalette.today()
	var side := px * EMBLEM_RATIO if player.emblem != null else 0.0
	var room := side + px * 0.4 if side > 0.0 else 0.0
	var line := _line(parent, [SandLine.piece(player.theme, px, palette.soft)], x, y, index)
	var left := x
	match _plan.align[index]:
		HORIZONTAL_ALIGNMENT_LEFT:
			line.position.x += room
		HORIZONTAL_ALIGNMENT_CENTER:
			line.position.x += room * 0.5
			left = x - (line.width() + room) * 0.5
		HORIZONTAL_ALIGNMENT_RIGHT:
			left = x - line.width() - room
	if side <= 0.0:
		return
	var mark := TextureRect.new()
	mark.texture = player.emblem
	mark.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	mark.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mark.modulate = palette.accent
	mark.size = Vector2.ONE * side
	mark.position = Vector2(left, y - px * 0.36 - side * 0.5)
	parent.add_child(mark)


func _make_icon(icon_id: String, at: Vector2) -> PaintedShape:
	var radius := _plan.icon_radius
	var texture := UserProfileLibrary.get_icon_texture(icon_id)
	var icon := PaintedShape.new(
		func(shape: PaintedShape) -> void:
			var palette := SandPalette.today()
			var ci := shape.get_canvas_item()
			UiKit.fill(
				ci, UiKit.ellipse(Vector2.ZERO, Vector2.ONE * (radius + ICON_RIM)), palette.soft
			)
			UiKit.fill(ci, UiKit.ellipse(Vector2.ZERO, Vector2.ONE * radius), palette.plate_low)
			if texture != null:
				var half := Vector2.ONE * (radius - 1.0)
				shape.draw_texture_rect(texture, Rect2(-half, half * 2.0), false)
	)
	icon.position = at
	return icon


# --- 動き --------------------------------------------------------------


## 相手の器が砂から立ち、名前を読めるだけ置いてから、盤面になる。
func _welcome(foe: Player, at: float) -> void:
	_texts.append(_write(foe, 1))
	var tween := _new_tween()
	if _patience != null:
		tween.tween_property(_patience, "modulate:a", 0.0, LEAVE_SECONDS)
		_patience.mouse_behavior_recursive = Control.MOUSE_BEHAVIOR_DISABLED
	tween.tween_property(_headline, "modulate:a", 0.0, LEAVE_SECONDS)
	_stand(tween, 1, at)
	tween.tween_callback(SoundBank.play.bind(SoundBank.Sfx.PLACE_HEAVY)).set_delay(at)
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
