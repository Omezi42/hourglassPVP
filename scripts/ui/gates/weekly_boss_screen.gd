class_name WeeklyBossScreen
extends ChallengeScreen
## 今週の主の画面(GameDesign.md 27章「今週の主の画面」)。日を背にした主の器と、今週の順位表。

const POSE := "weekly_boss"
const AGAIN := "何度でも挑める。いちばん良い1局が順位に載る"
const PRIZE := "倒すと 砂金 %d"
const BEST := "自己最高 %s"
const TALL := 300.0
const PORTRAIT_TALL := 330.0
const FOOT := 14.0
const SHADOW := Vector2(130.0, 15.0)
const SHADOW_SHIFT := Vector2(14.0, 0.0)
const SHADOW_ALPHA := 0.6
const POUR := Vector3(0.4, 0.6, 1.0)
const BOARD := Rect2(628.0, 100.0, 612.0, 346.0)
const PORTRAIT_BOARD := Rect2(408.0, 150.0, 296.0, 640.0)

var _boss: SoloGateData
var _week := ""
var _uid := ""
var _vessel := HourglassVessel.new()
var _shadow := PaintedShape.new(_paint_shadow)
var _standings := BossStandings.new()


func _init() -> void:
	super(POSE, WeeklyBoss.NAME)
	name = "WeeklyBossScreen"
	face.add_child(_standings)


func _ready() -> void:
	var ledge := _view.ledge(0)
	ledge.add_child(_shadow)
	ledge.add_child(_vessel)
	_read_week()
	super()


func open() -> void:
	_uid = StageReward.current_uid()
	_read_week()
	_stand()
	super()


func opened() -> void:
	_standings.open(_week, _uid)


func _read_week() -> void:
	_week = GameWeek.current()
	_boss = WeeklyBoss.boss_of(_week)


func _challenge() -> SoloChallenge:
	return SoloChallenge.of_week(_week, CardDeckSave.selected_deck())


func _show_challenge() -> void:
	var best := SoloProgress.weekly_best(_uid, _week)
	var note := PRIZE % SoloRewards.WEEKLY_GOLD
	if not best.is_empty():
		note = BEST % WeeklyBoss.main_text(_boss, int(best["turns"]), int(best["hp"]))
	var ready_to_go := _deck_ready()
	if not ready_to_go:
		note = SHORT_DECK % MatchState.DECK_SIZE
	_plank.show_challenge(_challenge(), _boss.description, 0, note, AGAIN)
	_plank.lock(not ready_to_go)


func _head_lines() -> PackedStringArray:
	return PackedStringArray([GameWeek.DEADLINE_TEXT])


func _compose() -> void:
	super()
	if not is_node_ready():
		return
	var board := PORTRAIT_BOARD if portrait else BOARD
	_standings.arrange(board, portrait)
	_stand()


func _stand() -> void:
	if _boss == null:
		return
	var x := SandLand.disc_of(POSE).x
	var foot := Vector2(x, SandLand.front_of(POSE, 0).crest_at(x) + FOOT)
	var tall := PORTRAIT_TALL if portrait else TALL
	_shadow.position = foot + SHADOW_SHIFT
	_vessel.position = foot
	_vessel.show_form(_boss.vessel, tall, tall * ScreenOrientation.pixel_scale())
	_vessel.pour(POUR.x, POUR.y, 0.0, POUR.z)


func _paint_shadow(shape: PaintedShape) -> void:
	UiKit.glow(shape.get_canvas_item(), Vector2.ZERO, SHADOW, Color(0.0, 0.0, 0.0, SHADOW_ALPHA))
