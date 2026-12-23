class_name CardMatchOpening
extends Control
## 相手が決まってから対局までの場面(GameDesign.md 11章 / Architecture.md 10.24節)。
## 日の前に両者の器が砂から立ち、名前が並び、器が沈んで板と2つの砂丘がせり上がると対局の盤面になる。
##
## 砂の面は盤面(`CardMatchStage`)と同じ姿を下げた所から始める。せり上がりきると下の盤面と同じ絵になるため、
## つなぎ目を見せずにこの場面だけを消せる。

const LANDSCAPE_POSE := "res://resources/sand_poses/opening.tres"
const PORTRAIT_POSE := "res://resources/sand_poses/opening_portrait.tres"
const FOE_FRONT := CardMatchStage.FOE_FRONT
const OWN_FRONT := CardMatchStage.OWN_FRONT

## 砂の面を描き終えてから見せるまでの間。
const APPEAR_DELAY := 0.08
const APPEAR_SECONDS := 0.24
const STAND_DELAY := 0.20
const FOE_STAND_DELAY := 0.18
const STAND_SECONDS := 0.42
const TEXT_SECONDS := 0.24
const TEXT_SHIFT := 10.0
## 相手の名前とテーマを読める間。
const READ_SECONDS := 1.0
const SINK_SECONDS := 0.28
const RISE_DELAY := 0.10
const RISE_SECONDS := 0.5
const LEAVE_SECONDS := 0.2

## 器はどちらもサンドの形(相手のデッキのカードを対局の前に明かさないため)。
const VESSEL_KEY := SandPalette.DEFAULT_KEY
const VESSEL_SAND := Vector2(0.58, 0.42)
## 器の台を砂へ埋める深さ。
const BURY := 8.0
## 待っているあいだ、相手の砂丘と板を自分の砂の下へ隠しておく深さ。
const HIDDEN := 70.0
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
var _cover: ColorRect
## 砂の面の、せり上がりきった位置。
var _rest: Array[Vector2] = []
## 0 = 名前を見せているあいだ、1 = 対局の盤面。
var _risen := 0.0
var _then := Callable()
var _tween: Tween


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
	## 名前を見せているあいだの、手前の砂の上端。
	var ground := 592.0
	var feet: Array[float] = [440.0, 840.0]
	var vessel_height := 372.0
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


static func _portrait_plan() -> Plan:
	var p := Plan.new()
	p.pose_path = PORTRAIT_POSE
	p.ground = 900.0
	p.feet = [190.0, 530.0]
	p.vessel_height = 384.0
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
	var own := _player_of(screen.bar_for(screen.my_side))
	if screen._match_kind == CurrencyRules.MatchKind.RANKED:
		foe.standing = str(screen._foe_note.get("tier", ""))
		own.standing = FoeStanding.standing_text(
			AccountService.rank_tier(), AccountService.rank_rating()
		)
	screen._opening.play(own, foe, then)


static func _player_of(band: MatchInfoBand) -> Player:
	var player := Player.new()
	player.icon_id = band.icon_id
	player.title = UserProfileLibrary.get_title_display(band.title_id)
	player.name = band.shown_name()
	return player


func playing() -> bool:
	return visible


func play(own: Player, foe: Player, then: Callable) -> void:
	stop()
	_then = then
	_build([own, foe])
	visible = true
	set_process(true)
	_run()


## 途中で打ち切る。続き(`then`)は呼ばない。
func stop() -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()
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


func _build(players: Array[Player]) -> void:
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
	for x in _plan.feet:
		_figures.append(_make_vessel(x))
	_make_plank(layout.rail_rect)
	for i in players.size():
		_texts.append(_write(players[i], i))
	_grains = SandGrains.new()
	add_child(_grains)
	# 砂の面を描き終えるまで隠しておく幕。
	_cover = ColorRect.new()
	_cover.color = SandPalette.today().sky_top
	_cover.size = size
	_cover.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_cover)
	_place_land()


func _make_vessel(x: float) -> HourglassVessel:
	var vessel := HourglassVessel.new()
	_middle.add_child(vessel)
	var height := _plan.vessel_height
	vessel.show_form(VESSEL_KEY, height, height * ScreenOrientation.pixel_scale())
	vessel.pour(VESSEL_SAND.x, VESSEL_SAND.y)
	vessel.position = Vector2(x, _sunk_y())
	return vessel


func _make_plank(rail: Rect2) -> void:
	_plank = PaintedShape.new(
		func(shape: PaintedShape) -> void:
			var face := Rect2(-PLANK_OUTSIDE, 0.0, rail.size.x + PLANK_OUTSIDE * 2.0, rail.size.y)
			SandSlab.draw_plank(shape.get_canvas_item(), face, SandPalette.today(), MatchRail.LIP)
	)
	_middle.add_child(_plank)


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


func _run() -> void:
	SoundBank.play(SoundBank.Sfx.MATCH_START)
	_tween = create_tween().set_parallel()
	_tween.tween_property(_cover, "modulate:a", 0.0, APPEAR_SECONDS).set_delay(APPEAR_DELAY)
	for i in _figures.size():
		_stand(i, STAND_DELAY + FOE_STAND_DELAY * i)
	var read_until := STAND_DELAY + FOE_STAND_DELAY + STAND_SECONDS + TEXT_SECONDS + READ_SECONDS
	for i in _figures.size():
		_sink(i, read_until)
	var rise_at := read_until + RISE_DELAY
	(
		_tween
		. tween_property(self, "_risen", 1.0, RISE_SECONDS)
		. set_delay(rise_at)
		. set_ease(Tween.EASE_IN_OUT)
		. set_trans(Tween.TRANS_SINE)
	)
	_tween.tween_callback(_puff.bind(size.x * 0.5, size.x * 0.5, RISE_GRAINS)).set_delay(rise_at)
	_tween.tween_callback(SoundBank.play.bind(SoundBank.Sfx.BOARD_OPEN)).set_delay(rise_at)
	var done := rise_at + RISE_SECONDS
	_tween.tween_callback(_hand_over).set_delay(done)
	_tween.tween_property(self, "modulate:a", 0.0, LEAVE_SECONDS).set_delay(done)
	_tween.chain().tween_callback(stop)


func _stand(index: int, at: float) -> void:
	var figure := _figures[index]
	(
		_tween
		. tween_property(figure, "position:y", _plan.ground + BURY, STAND_SECONDS)
		. set_delay(at)
		. set_ease(Tween.EASE_OUT)
		. set_trans(Tween.TRANS_BACK)
	)
	var width := _plan.vessel_height * 0.32
	_tween.tween_callback(_puff.bind(figure.position.x, width, STAND_GRAINS)).set_delay(at)
	var text := _texts[index]
	text.position.y = TEXT_SHIFT
	var text_at := at + STAND_SECONDS * 0.7
	_tween.tween_property(text, "modulate:a", 1.0, TEXT_SECONDS).set_delay(text_at)
	(
		_tween
		. tween_property(text, "position:y", 0.0, TEXT_SECONDS)
		. set_delay(text_at)
		. set_ease(Tween.EASE_OUT)
		. set_trans(Tween.TRANS_CUBIC)
	)


func _sink(index: int, at: float) -> void:
	var figure := _figures[index]
	(
		_tween
		. tween_property(figure, "position:y", _sunk_y(), SINK_SECONDS)
		. set_delay(at)
		. set_ease(Tween.EASE_IN)
		. set_trans(Tween.TRANS_CUBIC)
	)
	_tween.tween_callback(figure.hide).set_delay(at + SINK_SECONDS)
	_tween.tween_property(_texts[index], "modulate:a", 0.0, SINK_SECONDS).set_delay(at)


func _sunk_y() -> float:
	return _plan.ground + _plan.vessel_height + BURY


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
	spray.floor_y = _plan.ground + BURY
	_grains.burst(Vector2(x, _plan.ground), spray)


## 窓の大きさが変わると砂の面は元の位置へ描き直されるため、位置は毎コマ置き直す。
func _process(_delta: float) -> void:
	_place_land()


func _place_land() -> void:
	var left := 1.0 - _risen
	var own_drop := _plan.ground - _pose.fronts[OWN_FRONT].top
	var foe_drop := _plan.ground + HIDDEN - _pose.fronts[FOE_FRONT].top
	_sand.front_layer(OWN_FRONT).position = _rest[OWN_FRONT] + Vector2(0.0, own_drop * left)
	_sand.front_layer(FOE_FRONT).position = _rest[FOE_FRONT] + Vector2(0.0, foe_drop * left)
	_grains.position.y = own_drop * (left - 1.0)
	var rail_y := CardMatchLayout.current().rail_rect.position.y
	_plank.position.y = lerpf(rail_y, _plan.ground + HIDDEN * 0.5, left)
	if _risen > 0.0:
		var high := Vector2(_pose.disc_at.x, -_pose.disc_radius)
		_sand.move_disc(_pose.disc_at.lerp(high, _risen), _pose.glow * left)
