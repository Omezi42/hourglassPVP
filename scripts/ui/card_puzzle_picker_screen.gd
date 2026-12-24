class_name CardPuzzlePickerScreen
extends SandScreen
## リーサルパズルの問題を選ぶ画面(GameDesign.md 24章 / Architecture.md 10.12節)。
## 空に選んだ1問(`PuzzleBrief`)、板に「挑戦する」と今日の1問・エンドレス、砂に問題の並び(`PuzzleRack`)。

signal back_pressed
signal stage_selected(stage: PuzzleStageData)
## エンドレスが押された。出題は呼び出し側(`Main`)が `EndlessPuzzles.next()` で行う。
signal endless_selected

const TITLE := "リーサルパズル"
const INDEX := "一覧"
const SOLVED := "%d/%d 解いた"
const GO := "挑戦する"
const AGAIN := "もう一度解く"
const PRIZE := "初めて解くと %d砂金"
const DAILY := "今日の1問"
const DAILY_DONE := "クリア済み"
const ENDLESS := "エンドレス"
const ENDLESS_NOTE := "報酬なしの腕試し"

var _plan := Plan.new()
var _uid := ""
var _stage: PuzzleStageData
var _daily: PuzzleStageData
## 画面に出してある、解いた問題のid。解いて戻ったときに、ここからの差を見せる。
var _shown: Dictionary = {}
var _loaded := false
var _back := SandWord.make_back(TITLE)
var _index_word := SandWord.make(INDEX, SandWord.On.NIGHT)
var _count := PaintedShape.new(_paint_count)
var _brief := PuzzleBrief.new()
var _rack := PuzzleRack.new()
var _go := SandSlab.make(GO, Vector2.ZERO, UiPalette.T_BODY, SandSlab.Kind.MAIN)
var _daily_slab := SandSlab.make(DAILY, Vector2.ZERO, UiPalette.T_BODY, SandSlab.Kind.SIDE)
var _endless_slab := SandSlab.make(ENDLESS, Vector2.ZERO, UiPalette.T_BODY, SandSlab.Kind.SIDE)
var _index := PuzzleIndex.new()


## 横と縦の座標の組。字の位置は足元の線。
class Plan:
	extends RefCounted
	var back_at := Vector2(56.0, 60.0)
	var back_px := 34
	var count_at := Vector2(1224.0, 54.0)
	var count_px := 19
	var index_gap := 40.0
	var reach := SandWord.REACH
	var go := Rect2(44.0, 372.0, 664.0, 96.0)
	var go_px := 46
	var note_px := 17
	var daily := Rect2(722.0, 372.0, 252.0, 96.0)
	var endless := Rect2(988.0, 372.0, 252.0, 96.0)
	var side_px := 22
	var side_note_px := 15


static func _portrait_plan() -> Plan:
	var plan := Plan.new()
	plan.back_at = Vector2(30.0, 80.0)
	plan.back_px = 44
	plan.count_at = Vector2(688.0, 74.0)
	plan.count_px = 25
	plan.index_gap = 30.0
	plan.reach = Vector2(14.0, 26.0)
	plan.go = Rect2(24.0, 500.0, 672.0, 122.0)
	plan.go_px = 54
	plan.note_px = 23
	plan.daily = Rect2(24.0, 640.0, 329.0, 92.0)
	plan.endless = Rect2(367.0, 640.0, 329.0, 92.0)
	plan.side_px = 28
	plan.side_note_px = 21
	return plan


func _init() -> void:
	super(PuzzleBrief.POSE)
	visible = false
	for slab: SandSlab in [_go, _daily_slab, _endless_slab]:
		_view.ledge(0).add_child(slab)
	for part: CanvasItem in [_brief, _rack, _count, _index_word, _back]:
		face.add_child(part)
	# 窓は最後の子へ置く(後から足した子ほど手前に描かれる)。
	add_child(_index)


func _ready() -> void:
	EscClose.attach(self, back_pressed.emit)
	_back.pressed.connect(back_pressed.emit)
	_index_word.pressed.connect(func() -> void: _index.open(_solved(), _stage))
	_index.picked.connect(_choose)
	_rack.chosen.connect(_choose)
	_rack.touched.connect(_preview)
	_rack.drained.connect(_on_drained)
	_go.pressed.connect(func() -> void: stage_selected.emit(_stage))
	_daily_slab.pressed.connect(func() -> void: stage_selected.emit(_daily))
	_daily_slab.mouse_entered.connect(func() -> void: _preview(_daily))
	_daily_slab.mouse_exited.connect(_preview.bind(null))
	_endless_slab.pressed.connect(endless_selected.emit)
	apply_orientation(ScreenOrientation.is_portrait())


## 開くたびに `Main` が呼ぶ。解いて戻ったときは、解く前の姿で出しておく(続きは `opened()`)。
func open() -> void:
	var uid := StageReward.current_uid()
	if not _loaded or uid != _uid:
		_loaded = true
		_uid = uid
		_shown = _solved()
		_stage = null
	_daily = DailyPuzzle.today()
	_rack.show_solved(_shown)
	_choose(_stage if _stage != null else _next_stage(), false)
	_compose()


## 出し終えたとき(`Main` が呼ぶ)。解いた問題の砂が落ちきり、次のまだの問題へ移る。
func opened() -> void:
	_rack.celebrate(_solved(), func() -> void: _choose(_next_stage()))


## まだ解いていない、いちばん前の問題。全部解いていれば、いまの問題のまま。
func _next_stage() -> PuzzleStageData:
	for stage in PuzzleLibrary.all_stages():
		if not PuzzleProgress.is_cleared(_uid, stage.id):
			return stage
	return _stage if _stage != null else PuzzleLibrary.all_stages()[0]


func _solved() -> Dictionary:
	var solved := {}
	for stage in PuzzleLibrary.all_stages():
		if PuzzleProgress.is_cleared(_uid, stage.id):
			solved[stage.id] = true
	return solved


func _choose(stage: PuzzleStageData, moving := true) -> void:
	_stage = stage
	_rack.choose(stage, moving)
	_brief.show_stage(stage, moving)
	_show_go()


## 触れている問題を空で読めるようにする。離れたら、選んでいる問題へ戻す。
func _preview(stage: PuzzleStageData) -> void:
	_brief.show_stage(stage if stage != null else _stage)


func _on_drained(stage: PuzzleStageData) -> void:
	_shown[stage.id] = true
	_count.repaint()
	_show_go()


func _show_go() -> void:
	var done := _shown.has(_stage.id)
	_go.label = AGAIN if done else GO
	_go.note = "" if done else PRIZE % PuzzleProgress.CLEAR_REWARD
	_go.queue_redraw()


func _compose() -> void:
	if not is_node_ready():
		return
	_plan = _portrait_plan() if portrait else Plan.new()
	_back.place(_plan.back_at, _plan.back_px)
	var room := SandText.width_of(_count_text(), _plan.count_px)
	var index_at := _plan.count_at - Vector2(room + _plan.index_gap, 0.0)
	_index_word.place(index_at, _plan.count_px, HORIZONTAL_ALIGNMENT_RIGHT, _plan.reach)
	_brief.compose(portrait)
	_rack.compose(portrait, SandLand.ground_of(_pose_name, 1))
	_count.repaint()
	var go := _plan.go
	_daily_slab.visible = _daily != null
	if _daily == null and not portrait:
		go.size.x = _plan.daily.end.x - go.position.x
	_place(_go, go, _plan.go_px, _plan.note_px)
	_go.note_below = portrait
	_place(_daily_slab, _plan.daily, _plan.side_px, _plan.side_note_px)
	var endless := _plan.endless
	if _daily == null and portrait:
		endless = endless.merge(_plan.daily)
	_place(_endless_slab, endless, _plan.side_px, _plan.side_note_px)
	_endless_slab.note = ENDLESS_NOTE
	if _daily != null:
		var done := PuzzleProgress.is_cleared(_uid, _daily.id)
		_daily_slab.note = DAILY_DONE if done else PRIZE % PuzzleProgress.CLEAR_REWARD
	for slab: SandSlab in [_go, _daily_slab, _endless_slab]:
		slab.queue_redraw()


static func _place(slab: SandSlab, area: Rect2, px: int, note_px: int) -> void:
	slab.position = area.position
	slab.custom_minimum_size = area.size
	slab.size = area.size
	slab.font_size = px
	slab.note_font = note_px


func _count_text() -> String:
	return SOLVED % [_shown.size(), PuzzleLibrary.all_stages().size()]


func _paint_count(shape: PaintedShape) -> void:
	var right := HORIZONTAL_ALIGNMENT_RIGHT
	var soft := SandPalette.today().soft
	SandText.line(shape, _count_text(), _plan.count_at, _plan.count_px, soft, right)
