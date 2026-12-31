class_name ChoiceScreen
extends SandScreen
## 対局の種類・ソロモードを選ぶ画面(GameDesign.md 9章)。空の下に高さの違う板が並び、押すとそこへ進む。
## 手前の砂には使うデッキを並べる。
## 置き場所はどちらも同じ姿の地形(`choice`)の上。押した先へ移るのは `Main`。

signal back_pressed
signal deck_change_requested
signal ranked_requested
signal room_requested
signal cpu_requested
signal rank_requested
signal gate_requested
signal weekly_requested
signal puzzle_requested

enum Kind { BATTLE, SOLO }

const TITLES: Array[String] = ["対戦する", "ソロモード"]
const RANKED := "ランクマッチ"
const ROOM := "ルームマッチ"
const ROOM_NOTE := "合言葉で友達と"
const CPU := "CPU戦"
const CPU_NOTE := "好きなデッキで1局"
const GATES := "関門"
const GATES_NOTE := "特別なルールの相手に自分のデッキで1局"
## 日の前に立つ器。
const GATE_KEYS: Array[String] = ["gate"]
const PUZZLE := "リーサルパズル"
const RANKING := "ランキングを見る"
## 板の上に立てる器。ルームマッチは2つ向かい合い、CPU戦は1つ、パズルは砂が残りわずか。
const ROOM_KEYS: Array[String] = ["sand", "mirror"]
const CPU_KEYS: Array[String] = ["wheel"]
const PUZZLE_KEYS: Array[String] = ["sand"]
const PUZZLE_SHARE := 0.06

const BACK_AT := Vector2(56.0, 60.0)
const BACK_FONT := 34
const PORTRAIT_BACK_AT := Vector2(30.0, 80.0)
const PORTRAIT_BACK_FONT := 44
const BATTLE_RECTS: Array[Rect2] = [
	Rect2(44.0, 430.0, 520.0, 170.0),
	Rect2(584.0, 466.0, 316.0, 134.0),
	Rect2(920.0, 466.0, 316.0, 134.0),
]
const PORTRAIT_BATTLE_RECTS: Array[Rect2] = [
	Rect2(24.0, 474.0, 672.0, 112.0),
	Rect2(24.0, 734.0, 672.0, 112.0),
	Rect2(24.0, 994.0, 672.0, 112.0),
]
const SOLO_RECTS: Array[Rect2] = [
	Rect2(44.0, 430.0, 396.0, 170.0),
	Rect2(460.0, 466.0, 250.0, 134.0),
	Rect2(730.0, 466.0, 274.0, 134.0),
	Rect2(1024.0, 466.0, 212.0, 134.0),
]
const PORTRAIT_SOLO_RECTS: Array[Rect2] = [
	Rect2(24.0, 474.0, 672.0, 112.0),
	Rect2(24.0, 734.0, 326.0, 120.0),
	Rect2(370.0, 734.0, 326.0, 120.0),
	Rect2(24.0, 1002.0, 672.0, 104.0),
]
## 板の字(いちばん大きい板 / 脇の板)。
const FONTS := Vector2i(54, 36)
const SOLO_FONTS := Vector2i(54, 28)
const PORTRAIT_FONTS := Vector2i(58, 46)
const PORTRAIT_SOLO_FONTS := Vector2i(54, 36)
const NOTE_FONTS := Vector2i(18, 16)
const PORTRAIT_NOTE_FONT := 22
const VESSEL := 188.0
const PORTRAIT_VESSEL := 134.0
## 画面の幅いっぱいの板で、器を立てる場所。
const PORTRAIT_VESSEL_X := 536.0
const FLAG_FONT := 14
const PORTRAIT_FLAG_FONT := 20

## 空の左の日(段位の徽章。ソロモードでは関門の板に立つ器の背)と、その右の字。
const DISC_AT := Vector2(228.0, 252.0)
const PORTRAIT_DISC_AT := Vector2(200.0, 290.0)
const MEDAL := 90.0
const PORTRAIT_MEDAL := 94.0
const SKY_TEXT := Vector2(392.0, 226.0)
const PORTRAIT_SKY_TEXT := Vector2(392.0, 262.0)
const SKY_NAME := 36
const PORTRAIT_SKY_NAME := 42
const SKY_NOTE := 16
const PORTRAIT_SKY_NOTE := 22
const STAR_RADIUS := 14.0
const STAR_DROP := 34.0
const NOTE_DROP := 84.0
const LINK_DROP := 118.0
const PORTRAIT_LINK_DROP := 128.0
## 越えた強さの粒と、その下の進み具合。
const LIGHTS := Rect2(398.0, 145.0, 374.0, 0.0)
const LIGHTS_ACROSS := 11
const LIGHT := 4.8
const LIGHTS_TEXT := Vector2(396.0, 232.0)
const PORTRAIT_LIGHTS := Rect2(384.0, 176.0, 272.0, 118.0)
const PORTRAIT_LIGHTS_ACROSS := 6
const PORTRAIT_LIGHT := 6.4
const PORTRAIT_LIGHTS_TEXT := Vector2(372.0, 372.0)
## 2行目の右に空ける幅(縦の板の右端に合わせる)。
const LIGHTS_NOTE_MARGIN := 24.0
const LIGHTS_NOTE_DROP := 26.0
const PORTRAIT_LIGHTS_NOTE_DROP := 32.0
const GUIDE_HEIGHT := 292.0
const PORTRAIT_GUIDE_HEIGHT := 300.0

var kind := Kind.BATTLE
var _back := SandWord.make_back("")
var _ranking := SandWord.make(RANKING, SandWord.On.NIGHT)
var _sky := Control.new()
var _planks: Array[ChoicePlank] = []
var _deck_row := DeckRow.new()
var _standing: RankStanding
var _status: SoloStatus
var _watch := WaitingWatch.new()


func _init(p_kind: Kind) -> void:
	super("choice")
	kind = p_kind
	name = "BattleChoice" if kind == Kind.BATTLE else "SoloChoice"
	visible = false
	_sky.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sky.draw.connect(_draw_sky)
	middle.add_child(_sky)
	_back.label = TITLES[kind]
	_back.pressed.connect(func() -> void: back_pressed.emit())
	_deck_row.change_pressed.connect(func() -> void: deck_change_requested.emit())
	face.add_child(_deck_row)
	face.add_child(_back)
	add_child(_watch)
	if kind == Kind.BATTLE:
		_make_battle()
	else:
		_make_solo()
	var sand := PlankSand.new(_pose_name)
	_view.over_sand().add_child(sand)
	for plank in _planks:
		plank.sand = sand
		middle.add_child(plank)


func _make_battle() -> void:
	face.add_child(_ranking)
	_ranking.pressed.connect(func() -> void: rank_requested.emit())
	_add_plank(RANKED, "", ranked_requested)
	_add_plank(ROOM, ROOM_NOTE, room_requested, [0.5, 0.5])
	_add_plank(CPU, CPU_NOTE, cpu_requested, [0.5])
	_watch.counted.connect(_write_waiting)


func _make_solo() -> void:
	_add_plank(GATES, GATES_NOTE, gate_requested, [0.5])
	_add_plank(WeeklyBoss.NAME, "", weekly_requested, [0.5])
	_add_plank(PUZZLE, SoloStatus.PUZZLE, puzzle_requested, [PUZZLE_SHARE])
	_add_plank(CPU, CPU_NOTE, cpu_requested, [0.5])


func _add_plank(title: String, note: String, chosen: Signal, shares: Array = []) -> void:
	var plank := ChoicePlank.make_plank(title)
	plank.note = note
	plank.note_quiet = not _planks.is_empty()
	for share: float in shares:
		plank.add_vessel(share)
	plank.pressed.connect(func() -> void: chosen.emit())
	_planks.append(plank)


func _ready() -> void:
	EscClose.attach(self, back_pressed.emit)
	apply_orientation(ScreenOrientation.is_portrait())


## 出すたびに、段位・ソロモードの進み具合・使うデッキを読み直す。
func open() -> void:
	_deck_row.reload()
	var ready_to_battle := CardDeckSave.selected_deck().size() == MatchState.DECK_SIZE
	if kind == Kind.BATTLE:
		_standing = RankStanding.current()
		for plank in _planks:
			plank.disabled = not ready_to_battle
		_write_waiting()
	else:
		_status = SoloStatus.current()
		_planks[3].disabled = not ready_to_battle
		_planks[3].note_is_reason = not ready_to_battle
		_planks[3].note = (
			CPU_NOTE if ready_to_battle else HomePlank.SHORT_DECK % MatchState.DECK_SIZE
		)
		_write_solo()
	_compose()


## 出し終えてから読む(見えていない画面は通信しない)。
func opened() -> void:
	if kind == Kind.BATTLE:
		_watch.look()
		return
	# この画面を組んだコマは長いので、次のコマで頼む。
	get_tree().process_frame.connect(GateScreen.prepare, CONNECT_ONE_SHOT)
	if await _status.fetch_weekly_rank():
		_write_solo()


func _write_waiting() -> void:
	_planks[0].note = _watch.line()
	_planks[0].queue_redraw()


func _write_solo() -> void:
	_planks[1].note = _status.weekly_name()
	_planks[1].note_tail = _status.weekly_state()
	var note := _status.puzzle_note()
	_planks[2].note = SoloStatus.PUZZLE if note.is_empty() else note
	_planks[2].note_tail = _status.puzzle_tail()
	_planks[2].note_quiet = not _status.puzzle_waiting()
	for plank in _planks:
		plank.queue_redraw()


func _compose() -> void:
	if not is_node_ready():
		return
	_back.place(
		PORTRAIT_BACK_AT if portrait else BACK_AT, PORTRAIT_BACK_FONT if portrait else BACK_FONT
	)
	var at := PORTRAIT_SKY_TEXT if portrait else SKY_TEXT
	at.y += PORTRAIT_LINK_DROP if portrait else LINK_DROP
	_ranking.place(at, PORTRAIT_SKY_NOTE if portrait else SKY_NOTE)
	_deck_row.arrange(portrait)
	var rects := _rects()
	for i in _planks.size():
		_place_plank(_planks[i], rects[i], i == 0)
	_stand_vessels()
	_point_next()
	_sky.queue_redraw()


func _rects() -> Array[Rect2]:
	if kind == Kind.BATTLE:
		return PORTRAIT_BATTLE_RECTS if portrait else BATTLE_RECTS
	return PORTRAIT_SOLO_RECTS if portrait else SOLO_RECTS


func _place_plank(plank: ChoicePlank, rect: Rect2, main: bool) -> void:
	plank.lay_at(rect, HomeLayout.of(portrait).press_zoom())
	var fonts := FONTS if kind == Kind.BATTLE else SOLO_FONTS
	if portrait:
		fonts = PORTRAIT_FONTS if kind == Kind.BATTLE else PORTRAIT_SOLO_FONTS
	plank.font_size = fonts.x if main else fonts.y
	plank.note_font = NOTE_FONTS.x if main else NOTE_FONTS.y
	if portrait:
		plank.note_font = PORTRAIT_NOTE_FONT
	plank.queue_redraw()


func _stand_vessels() -> void:
	var height := PORTRAIT_VESSEL if portrait else VESSEL
	if kind == Kind.BATTLE:
		_planks[1].stand(ROOM_KEYS, _vessel_x(_planks[1]), height)
		_planks[2].stand(CPU_KEYS, _vessel_x(_planks[2]), height)
		return
	var boss := WeeklyBoss.boss_of(GameWeek.current())
	_planks[1].stand([boss.vessel], _vessel_x(_planks[1]), height)
	_planks[2].stand(PUZZLE_KEYS, _vessel_x(_planks[2]), height)
	_planks[3].stand(CPU_KEYS, _vessel_x(_planks[3]), height)
	var disc := PORTRAIT_DISC_AT if portrait else DISC_AT
	var tall := PORTRAIT_GUIDE_HEIGHT if portrait else GUIDE_HEIGHT
	_planks[0].stand(GATE_KEYS, disc.x - _planks[0].position.x, tall)


func _vessel_x(plank: ChoicePlank) -> float:
	if portrait and plank.size.x > PORTRAIT_VESSEL_X:
		return PORTRAIT_VESSEL_X
	return plank.size.x * 0.5


func _point_next() -> void:
	var step := NextStep.current()
	var px := PORTRAIT_FLAG_FONT if portrait else FLAG_FONT
	for i in _planks.size():
		var on := false
		if kind == Kind.BATTLE:
			on = step == NextStep.Entry.CPU and i == 2
		else:
			on = (
				(step == NextStep.Entry.GATES and i == 0)
				or (step == NextStep.Entry.PUZZLE and i == 2)
			)
		_planks[i].point_here(on and not _planks[i].disabled, px)


func _draw_sky() -> void:
	if kind == Kind.BATTLE:
		_draw_standing()
	else:
		_draw_progress()


## 日の中に段位の徽章、右に段位名・★・次の段位まで。
func _draw_standing() -> void:
	if _standing == null:
		return
	var palette := SandPalette.today()
	var disc := PORTRAIT_DISC_AT if portrait else DISC_AT
	var radius := PORTRAIT_MEDAL if portrait else MEDAL
	var plain := TextGlyphs.ui_font()
	RankMedal.draw_medal(_sky, disc, radius, _standing.tier, UiFonts.display_font(plain))
	var at := PORTRAIT_SKY_TEXT if portrait else SKY_TEXT
	var name_px := PORTRAIT_SKY_NAME if portrait else SKY_NAME
	SandText.title(_sky, _standing.label(), at, name_px, palette.text)
	var star := at + Vector2(STAR_RADIUS, STAR_DROP)
	_standing.draw_stars(_sky, star, STAR_RADIUS, palette)
	var note := PORTRAIT_SKY_NOTE if portrait else SKY_NOTE
	var foot := at + Vector2(0.0, NOTE_DROP)
	SandText.line(_sky, _standing.next_line(), foot, note, palette.soft)


## 越えた強さの粒と、その下に進み具合。
func _draw_progress() -> void:
	if _status == null:
		return
	var palette := SandPalette.today()
	if portrait:
		GateLights.draw_all(
			_sky, PORTRAIT_LIGHTS, PORTRAIT_LIGHTS_ACROSS, PORTRAIT_LIGHT, _status.uid
		)
	else:
		GateLights.draw_all(_sky, LIGHTS, LIGHTS_ACROSS, LIGHT, _status.uid)
	var at := PORTRAIT_LIGHTS_TEXT if portrait else LIGHTS_TEXT
	var body := PORTRAIT_SKY_NOTE + 2 if portrait else SKY_NOTE + 4
	var note := PORTRAIT_SKY_NOTE - 2 if portrait else SKY_NOTE
	# 隣の板に立つ器へ届かないよう、状態は2行に分ける。
	var rows := GateScreen.progress_lines(_status.uid)
	SandText.line(_sky, rows[0], at, body, palette.text)
	if rows.size() > 1:
		at.y += PORTRAIT_LIGHTS_NOTE_DROP if portrait else LIGHTS_NOTE_DROP
		var room := ScreenOrientation.base_size().x - at.x - LIGHTS_NOTE_MARGIN
		SandText.line(_sky, rows[1], at, SandText.fit(rows[1], note, room), palette.soft)
