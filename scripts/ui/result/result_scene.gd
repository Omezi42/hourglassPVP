class_name ResultScene
extends Control
## 結果の場面(GameDesign.md 9章「結果とログ」/ Architecture.md 10.24節)。
## 空に日、その前に器、砂から上がる板、手前の砂に受け取ったもの。画面いっぱいの1つの場面で、下の盤面は見せない。
##
## 対局の結果(`CardMatchResult`)と、パズル・ソロモードの結果(`CardChallengeResult`)が中身(`Sheet`)だけを替えて使う。
## 順番は「日が動く・器が立つ → 勝敗 → 内訳 → 受け取ったもの → 板」。**板が上がりきるまで押せない**
## (読む前に板へ手が行かないため)。

## 板が上がりきって、押せるようになった。
signal settled

const SUN_DELAY := 0.10
const SUN_SECONDS := 0.90
## 日が隠れる深さ(半径に対する比)。
const SUN_DROP := 1.25
const NIGHT_TINT := Color(0.80, 0.77, 0.88)
const RAYS := 28
const RAY_INNER := 1.09
const RAY_LENGTHS: Array[float] = [1.25, 1.16]
const RAY_WIDTH := 3.0
const RAY_ALPHA := 0.55
## 砂丘に掛かる向きの光は描かない(角度の sin)。
const RAY_LOWEST := 0.45

## 場面が替わりきってから立つ(透けているあいだは、砂の中の器と板が見えてしまうため)。
const STAND_DELAY := UiPalette.DUR_SHOW
const STAND_SECONDS := 0.42
## 器の中の砂。負けは、上の部屋が尽きるまで落ちる。
const FULL_SAND := Vector2(0.58, 0.42)
const SPENT_SAND := Vector2(0.0, 1.0)
const DRAIN_SECONDS := 1.1
const FOOT_SHADE := Vector2(0.4, 9.0)
const FOOT_SHADE_ALPHA := 0.7
const EMBLEM_RATIO := 0.30

const TEXT_DELAY := 0.40
const TEXT_STAGGER := 0.14
const TEXT_SECONDS := 0.24
const TEXT_SHIFT := 10.0
const COUNT_SECONDS := 0.45
const PLANK_SECONDS := 0.36
## 板が隠れるまで下げる余白(板の上の面のぶん)。
const PLANK_CLEAR := 30.0

const STAND_GRAINS := 70
const PLANK_GRAINS := 90
const GOLD_GRAINS := 60
const GRAIN_SIZE := 4.0
## 行の横に小さく添える語の大きさ(行の字に対する比)。
const LINE_NOTE_RATIO := 0.8
## 砂の上の行の、前置きと濃い字の間・その後ろの添える語の間(字の大きさに対する比)。
const NOTE_GAPS: Array[float] = [0.0, 0.5, 1.0]

var main: SandSlab
var small: Array[SandSlab] = []
var link: LinkButton

var _sheet: Sheet
var _layout: ResultLayout
var _pose: SandPose
var _sand: SandScene
## 空と手前の砂のあいだ。光・板・器。
var _middle: Control
var _planks: Control
var _vessel: HourglassVessel
var _figure: Control
var _shade: PaintedShape
var _texts: Control
var _grains: SandGrains
var _gold: SandLine
var _rank: RankStars
var _tween: Tween


## 押すもの1つ。
class Action:
	extends RefCounted
	var label := ""
	var note := ""
	var press := Callable()


## 場面の中身。空の欄は行ごと出さない。
class Sheet:
	extends RefCounted
	## 日が昇る(勝ち・クリア・引き分け)か、沈む(負け)か。
	var risen := true
	var card: CardData
	## 大きな字の上の所属(パズル・ソロモード)。
	var eyebrow := ""
	## 所属の横に明るい字で添える語(「上級」)。
	var eyebrow_tail := ""
	var head := ""
	## 勝敗の字の下の行。
	var lines: Array[String] = []
	## 最初の行の横に小さく添える語(「相手 速攻」)。
	var line_note := ""
	## 「あと N 体」のような、数字だけを大きく出す行。数字が負なら数字を出さない。
	var value_lead := ""
	var value := -1
	var value_tail := ""
	## 両者の名前とHP。
	var scores: Array[Array] = []
	## ランクマッチで動いた段位。
	var rank: RankChange
	var gold := 0
	var gold_note := ""
	## 砂の上の小さな行(1行の形は `MatchReward.lines`)。
	var notes: Array[PackedStringArray] = []
	## 砂に並べるものを作る(`func(layout: ResultLayout) -> Control`)。
	var tray := Callable()
	## 内訳の下の下線つきの1行。
	var link := ""
	var link_press := Callable()
	var main: Action
	var small: Array[Action] = []


static func action(label: String, press: Callable, note := "") -> Action:
	var made := Action.new()
	made.label = label
	made.press = press
	made.note = note
	return made


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	visibility_changed.connect(_on_visibility_changed)


func _ready() -> void:
	PortraitModal.watch(self, relayout)


func open(sheet: Sheet) -> void:
	_sheet = sheet
	visible = true
	_build(ResultLayout.current())
	_play()


## 画面の向きが変わった。動きは打ち切り、出しきった形で置き直す。
func relayout() -> void:
	size = Vector2(ScreenOrientation.base_size())
	if visible and _sheet != null and _layout != ResultLayout.current():
		_build(ResultLayout.current())
		_settle()


func _on_visibility_changed() -> void:
	if not visible:
		_clear()


func _clear() -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()
	if _sand != null:
		for part: Node in [_sand, _texts, _grains]:
			remove_child(part)
			part.queue_free()
	_sand = null
	main = null
	small = []
	link = null
	_vessel = null
	_gold = null
	_rank = null


# --- 組み立て ----------------------------------------------------------


func _build(layout: ResultLayout) -> void:
	_clear()
	_layout = layout
	size = layout.screen_size
	_pose = load(layout.pose_path)
	_sand = SandScene.new()
	add_child(_sand)
	_sand.show_pose(_pose, SandPalette.today(), size)
	_middle = _layer()
	_sand.slip_behind_front(_middle)
	_middle.add_child(_make_rays())
	_planks = _layer()
	_middle.add_child(_planks)
	_make_planks()
	_make_figure()
	_texts = _layer()
	add_child(_texts)
	_write_texts()
	_grains = SandGrains.new()
	add_child(_grains)


func _layer() -> Control:
	var layer := Control.new()
	layer.size = size
	layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return layer


func _make_rays() -> PaintedShape:
	var tone := Color(SandPalette.today().disc_color, RAY_ALPHA)
	var radius := _pose.disc_radius
	var rays := PaintedShape.new(
		func(shape: PaintedShape) -> void:
			for i in RAYS:
				var way := Vector2.from_angle(TAU * i / RAYS)
				if way.y > RAY_LOWEST:
					continue
				var reach := radius * RAY_LENGTHS[i % RAY_LENGTHS.size()]
				ShapePaint.polyline(
					shape.get_canvas_item(),
					PackedVector2Array([way * radius * RAY_INNER, way * reach]),
					tone,
					RAY_WIDTH,
					true
				)
	)
	rays.name = "Rays"
	rays.position = _pose.disc_at
	rays.visible = _sheet.risen
	return rays


func _make_planks() -> void:
	var count := _sheet.small.size()
	main = _slab(_sheet.main, _layout.plank_rect(count), _layout.main_font, SandSlab.Kind.MAIN)
	main.note = _sheet.main.note
	main.note_font = _layout.main_note_font
	main.note_below = _layout.portrait
	var words: Array[float] = []
	for one in _sheet.small:
		words.append(SandText.width_of(one.label, _layout.small_font))
	var rects := _layout.small_rects(words)
	for i in count:
		small.append(_slab(_sheet.small[i], rects[i], _layout.small_font, SandSlab.Kind.SIDE))


func _slab(from: Action, rect: Rect2, px: int, kind: SandSlab.Kind) -> SandSlab:
	var slab := SandSlab.make(from.label, rect.size, px, kind)
	slab.position = rect.position
	slab.text_height = minf(rect.size.y, _layout.plank_text)
	slab.pressed.connect(from.press)
	_planks.add_child(slab)
	SoundBank.wire_tree(slab)
	return slab


## 器と、板に落ちる影。砂術は紋章の丸。
func _make_figure() -> void:
	var height := _layout.vessel_height
	_figure = Control.new()
	_figure.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_figure.position = _layout.foot
	_middle.add_child(_figure)
	_shade = PaintedShape.new(
		func(shape: PaintedShape) -> void:
			UiKit.glow(
				shape.get_canvas_item(),
				Vector2.ZERO,
				Vector2(height * FOOT_SHADE.x, FOOT_SHADE.y),
				Color(SandPalette.today().plate_low, FOOT_SHADE_ALPHA)
			)
	)
	_figure.add_child(_shade)
	var card := _sheet.card
	if card == null:
		return
	if HourglassForms.has_vessel(card.art_key()):
		_vessel = HourglassVessel.new()
		_figure.add_child(_vessel)
		_vessel.show_form(card.art_key(), height, height * ScreenOrientation.pixel_scale())
		_pour(FULL_SAND)
		return
	var seal := PaintedShape.new(
		func(shape: PaintedShape) -> void:
			var middle := Vector2(0.0, -height * 0.5)
			SandMarks.seal(shape, middle, height * EMBLEM_RATIO, card)
	)
	_figure.add_child(seal)


func _pour(levels: Vector2) -> void:
	if _vessel == null:
		return
	var flowing := levels.x > 0.0 and levels.x < FULL_SAND.x
	_vessel.pour(levels.x, levels.y, 0.0, 1.0 if flowing else 0.0)


func _write_texts() -> void:
	var l := _layout
	var palette := SandPalette.today()
	var framed := not _sheet.eyebrow.is_empty()
	if framed:
		var px := l.eyebrow_font
		var belong: Array[SandLine.Piece] = [SandLine.piece(_sheet.eyebrow, px, palette.soft)]
		if not _sheet.eyebrow_tail.is_empty():
			belong.append(SandLine.piece(_sheet.eyebrow_tail, px, palette.text, px))
		_line(belong, l.eyebrow_at)
	var tone := palette.text if _sheet.risen else palette.soft
	var head_font := l.framed_head_font if framed else l.head_font
	var head := SandLine.title(_sheet.head, head_font, tone, l.head_tracking)
	var room := l.framed_head_room if framed else l.head_room
	_line([head], l.framed_head_at if framed else l.head_at, room)
	var at := l.framed_line_at if framed else l.line_at
	for i in _sheet.lines.size():
		var row: Array[SandLine.Piece] = [
			SandLine.piece(_sheet.lines[i], l.line_font, palette.text)
		]
		if i == 0 and not _sheet.line_note.is_empty():
			var small_px := roundi(l.line_font * LINE_NOTE_RATIO)
			row.append(SandLine.piece(_sheet.line_note, small_px, palette.soft, l.line_font))
		_line(row, at)
		at.y += l.line_pitch
	if not _sheet.value_lead.is_empty():
		_write_value(at)
	if not _sheet.link.is_empty():
		_make_link(at)
	for i in _sheet.scores.size():
		_write_score(i)
	if _sheet.rank != null:
		_rank = RankStars.new(_sheet.rank, l.rank_font)
		_rank.position = l.rank_at
		_rank.in_row = l.portrait
		_texts.add_child(_rank)
	_write_sand()


func _line(pieces: Array[SandLine.Piece], at: Vector2, room := -1.0, align := -1) -> SandLine:
	var line := SandLine.new()
	line.align = (align if align >= 0 else _layout.head_align) as HorizontalAlignment
	line.room = room if room > 0.0 else _layout.line_room
	line.position = at
	line.write(pieces)
	_texts.add_child(line)
	return line


## 数字だけを大きく出す行(あとどれだけか、どれだけ残したかを一目で読ませる)。
func _write_value(at: Vector2) -> void:
	var palette := SandPalette.today()
	var px := _layout.line_font
	var gap := px * 0.5
	var pieces: Array[SandLine.Piece] = [SandLine.piece(_sheet.value_lead, px, palette.text)]
	if _sheet.value >= 0:
		pieces.append(SandLine.piece(str(_sheet.value), _layout.value_font, palette.accent, gap))
		at.y += _layout.value_drop - _layout.line_pitch
	pieces.append(SandLine.piece(_sheet.value_tail, px, palette.text, gap))
	_line(pieces, at)


func _write_score(index: int) -> void:
	var l := _layout
	var palette := SandPalette.today()
	var tone := palette.text if index == 0 else palette.soft
	var at := l.score_at[index]
	var title := str(_sheet.scores[index][0])
	var points := str(_sheet.scores[index][1])
	if l.score_stacked:
		var head: Array[SandLine.Piece] = [SandLine.piece(title, l.score_name_font, palette.soft)]
		_line(head, at, l.score_room, l.score_align)
		var number: Array[SandLine.Piece] = [SandLine.piece(points, l.score_font, tone)]
		_line(number, at + Vector2(-2.0, l.score_drop), l.score_room, l.score_align)
		return
	var row: Array[SandLine.Piece] = [
		SandLine.piece(title, l.score_name_font, tone),
		SandLine.piece(points, l.score_font, tone, l.score_font * 0.4)
	]
	_line(row, at, l.score_room, l.score_align)


## 手前の砂の上。得た砂金を大きく、続く行を小さく。
func _write_sand() -> void:
	var l := _layout
	var palette := SandPalette.today()
	if _sheet.gold > 0:
		_gold = _line([], l.gold_at, l.gold_room, HORIZONTAL_ALIGNMENT_LEFT)
		_count_gold(_sheet.gold)
	if _sheet.tray.is_valid():
		var tray: Control = _sheet.tray.call(l)
		if tray != null:
			_texts.add_child(tray)
	var gifted := _sheet.tray.is_valid()
	var at := l.gift_note_at if gifted else l.note_at
	var side := l.gift_note_align if gifted else l.note_align
	if not l.portrait and not gifted:
		at.y -= l.note_pitch * maxi(_sheet.notes.size() - 1, 0)
	for note in _sheet.notes:
		var pieces: Array[SandLine.Piece] = []
		for i in note.size():
			var tone := palette.ink if i == 1 else palette.ink_soft
			pieces.append(SandLine.piece(note[i], l.note_font, tone, l.note_font * NOTE_GAPS[i]))
		_line(pieces, at, l.note_room, side)
		at.y += l.note_pitch


func _count_gold(amount: float) -> void:
	var l := _layout
	var palette := SandPalette.today()
	var tail := CurrencyRules.CURRENCY_NAME + _sheet.gold_note
	_gold.write(
		[
			SandLine.piece("+%d" % roundi(amount), l.gold_font, palette.ink),
			SandLine.piece(tail, l.gold_unit_font, palette.ink_soft, l.gold_unit_font * 0.4)
		]
	)


func _make_link(at: Vector2) -> void:
	var palette := SandPalette.today()
	link = LinkButton.new()
	link.text = _sheet.link
	link.underline = LinkButton.UNDERLINE_MODE_ALWAYS
	link.add_theme_font_size_override("font_size", _layout.line_font - 2)
	link.add_theme_color_override("font_color", palette.accent)
	for state in ["font_hover_color", "font_pressed_color"]:
		link.add_theme_color_override(state, palette.text)
	link.pressed.connect(_sheet.link_press)
	_texts.add_child(link)
	link.reset_size()
	link.position = at - Vector2(0.0, link.size.y * 0.7)
	if _layout.head_align == HORIZONTAL_ALIGNMENT_CENTER:
		link.position.x -= link.size.x * 0.5


# --- 動き --------------------------------------------------------------


func _play() -> void:
	modulate.a = 0.0
	_let_press(false)
	_tween = create_tween().set_parallel()
	_tween.tween_property(self, "modulate:a", 1.0, UiPalette.DUR_SHOW)
	_play_sun()
	_play_figure()
	var at := TEXT_DELAY
	for node: Control in _texts.get_children():
		_reveal(node, at)
		if node == _gold:
			_play_gold(at)
		if node == _rank:
			_rank.play(_tween, at + TEXT_SECONDS)
		at += TEXT_STAGGER
	_play_planks(at + TEXT_SECONDS)


func _reveal(node: Control, at: float) -> void:
	var rest := node.position.y
	node.modulate.a = 0.0
	node.position.y = rest + TEXT_SHIFT
	_tween.tween_property(node, "modulate:a", 1.0, TEXT_SECONDS).set_delay(at)
	(
		_tween
		. tween_property(node, "position:y", rest, TEXT_SECONDS)
		. set_delay(at)
		. set_ease(Tween.EASE_OUT)
		. set_trans(Tween.TRANS_CUBIC)
	)


func _play_sun() -> void:
	var rays: PaintedShape = _middle.get_node("Rays")
	rays.modulate.a = 0.0
	_place_sun(0.0)
	(
		_tween
		. tween_method(_place_sun, 0.0, 1.0, SUN_SECONDS)
		. set_delay(SUN_DELAY)
		. set_ease(Tween.EASE_OUT)
		. set_trans(Tween.TRANS_CUBIC)
	)
	_tween.tween_property(rays, "modulate:a", 1.0, TEXT_SECONDS).set_delay(SUN_SECONDS)


## `amount` は動きの進み。勝ちは地平線の下から昇り、負けは空から沈む。
func _place_sun(amount: float) -> void:
	var height := amount if _sheet.risen else 1.0 - amount
	var drop := _pose.disc_radius * SUN_DROP * (1.0 - height)
	_sand.move_disc(_pose.disc_at + Vector2(0.0, drop), _pose.glow * height)
	if not _sheet.risen:
		var tint := Color.WHITE.lerp(NIGHT_TINT, amount)
		_sand.light(SandScene.SKY, tint)
		_sand.light(0, tint)


## 器は砂から立ち、板が上がるときに板へ載る。
func _play_figure() -> void:
	var deep := _layout.sand_y + _layout.vessel_height
	_figure.position.y = deep
	_figure.visible = false
	_shade.modulate.a = 0.0
	_tween.tween_callback(_figure.show).set_delay(STAND_DELAY)
	(
		_tween
		. tween_property(_figure, "position:y", _layout.sand_y, STAND_SECONDS)
		. set_delay(STAND_DELAY)
		. set_ease(Tween.EASE_OUT)
		. set_trans(Tween.TRANS_BACK)
	)
	(
		_tween
		. tween_callback(_puff.bind(_layout.foot.x, _layout.vessel_height * 0.6, STAND_GRAINS))
		. set_delay(STAND_DELAY)
	)
	if not _sheet.risen:
		_tween.tween_method(_pour, FULL_SAND, SPENT_SAND, DRAIN_SECONDS).set_delay(STAND_SECONDS)


## 砂の縁に沿って、押しのけられた砂が跳ねる。
func _puff(x: float, width: float, count: int) -> void:
	var palette := SandPalette.today()
	var colors := [palette.sand_hi, palette.sand_mid, palette.sand_hi.lightened(0.2)]
	var spray := SandGrains.spray(count, colors, Vector2(width, 4.0), Vector2(0.0, -190.0))
	spray.spread = Vector2(130.0, 130.0)
	spray.size = GRAIN_SIZE
	spray.floor_y = _pose.fronts[0].top + 6.0
	_grains.burst(Vector2(x, _pose.fronts[0].top), spray)


## 器からこぼれた砂が、砂金の数字へ集まる。
func _play_gold(at: float) -> void:
	var palette := SandPalette.today()
	_count_gold(0.0)
	_tween.tween_method(_count_gold, 0.0, float(_sheet.gold), COUNT_SECONDS).set_delay(at)
	_tween.tween_callback(SoundBank.play.bind(SoundBank.Sfx.GOLD)).set_delay(at)
	var colors := [palette.accent, palette.sand_hi, palette.text]
	var spray := SandGrains.spray(GOLD_GRAINS, colors, Vector2(40.0, 8.0), Vector2.ZERO)
	spray.life = 0.5
	spray.size = GRAIN_SIZE
	var from := Vector2(_layout.foot.x, _pose.fronts[0].top)
	var to := _layout.gold_at + Vector2(_layout.gold_font, -_layout.gold_font * 0.4)
	var flow := func() -> void:
		_grains.stream(from, to, Vector2(_layout.gold_font * 1.4, 14.0), 70.0, 0.22, spray)
	_tween.tween_callback(flow).set_delay(maxf(at - 0.25, 0.0))


func _play_planks(at: float) -> void:
	_raise_planks(0.0)
	_planks.visible = false
	_tween.tween_callback(_planks.show).set_delay(at)
	(
		_tween
		. tween_method(_raise_planks, 0.0, 1.0, PLANK_SECONDS)
		. set_delay(at)
		. set_ease(Tween.EASE_OUT)
		. set_trans(Tween.TRANS_CUBIC)
	)
	_tween.tween_property(_shade, "modulate:a", 1.0, PLANK_SECONDS).set_delay(at)
	var plank := _layout.plank
	_tween.tween_callback(_puff.bind(plank.get_center().x, plank.size.x, PLANK_GRAINS)).set_delay(
		at
	)
	_tween.tween_callback(_let_press.bind(true)).set_delay(at + PLANK_SECONDS)


func _raise_planks(amount: float) -> void:
	var hidden := _layout.sand_y - _layout.plank.position.y + PLANK_CLEAR
	_planks.position.y = hidden * (1.0 - amount)
	if amount > 0.0:
		_figure.position.y = minf(_layout.sand_y, _layout.foot.y + _planks.position.y)


func _let_press(on: bool) -> void:
	var filter := Control.MOUSE_FILTER_STOP if on else Control.MOUSE_FILTER_IGNORE
	main.mouse_filter = filter
	for slab in small:
		slab.mouse_filter = filter
	if link != null:
		link.mouse_filter = filter
	if on:
		settled.emit()


## 出しきった形。
func _settle() -> void:
	modulate.a = 1.0
	_place_sun(1.0)
	_pour(FULL_SAND if _sheet.risen else SPENT_SAND)
	_let_press(true)
