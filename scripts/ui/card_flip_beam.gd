class_name CardFlipBeam
extends Control
## 反転の砂の筋(GameDesign.md 9章)。**誰がその駒に手を出したのかを、砂が走る向きで示す。**
## 行った側の砂丘の端から対象の足元へ砂が一筋に走り、届いた瞬間に駒が返る。
## 相手のドローも、山札の字から手札の字へ流れる砂で見せる(中身は伏せるため、札を出さない)。

const SECONDS := 0.2
const GRAINS := 70
const RUN_WIDTH := Vector2(9.0, 3.0)
const RUN_SWAY := 16.0
const DRAW_SECONDS := 0.34
const DRAW_GRAINS := 46
const DRAW_LIFT := 22.0

## 砂粒と跡の道具(`CardMatchArrange` が渡す)。
var stage: SandStage


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## 反転を見せる。通常の反転は自分の駒しか対象に取れないが、**反転権(GameDesign.md 2章)は
## 敵味方どちらの駒も対象に取れる**ため、手を出した側(`actor_side`)と駒の持ち主(`side`)を別々に受け取る。
func play_flip(screen: Control, side: int, slot: int, actor_side: int = side) -> void:
	var view: CardView = screen.view_at(side, slot)
	# 状態は手を打った瞬間に入れ替わっているが、数字は駒が回り切るまで据え置く。
	view.stats.hold(screen.state.board[side][slot])
	await _run_to(view, actor_side == screen.my_side)
	view.motion.play_flip()


## 行った側の砂丘の端(自分=手前、相手=奥)から、対象の足元まで砂が走る。
func _run_to(view: CardView, own: bool) -> void:
	var foot := view.motion.foot()
	var bands := MatchBandPlan.own if own else MatchBandPlan.foe
	var area: Rect2 = bands.call(CardMatchLayout.current().portrait).area
	var edge := area.position.y if own else area.end.y
	var from := Vector2(lerpf(foot.x, area.get_center().x, 0.35), edge)
	var sway := RUN_SWAY * signf(foot.x - from.x + 0.01)
	var way := func(k: float) -> Vector2:
		return from.lerp(foot, k) + Vector2(sin(k * PI) * sway, 0.0)
	var ground := stage.own if own else stage.foe
	var colors := (ground.dust as Array).map(func(c: Color) -> Color: return c.lightened(0.3))
	var how := SandGrains.spray(GRAINS, colors, RUN_WIDTH, Vector2(0.0, -70.0))
	how.spread = Vector2(90.0, 60.0)
	how.life = 0.35
	how.gravity = 520.0
	stage.grains.trail(SECONDS, way, how)
	var track := PackedVector2Array()
	for i in 9:
		track.append(way.call(i / 8.0))
	stage.traces.groove(ground, track, 0.5)
	await get_tree().create_timer(SECONDS).timeout


## 相手のドロー: 山札の字から手札の字へ砂が流れる。
func play_draw(from: Vector2, to: Vector2) -> void:
	var how := SandGrains.spray(DRAW_GRAINS, stage.foe.dust, Vector2(16, 4), Vector2.ZERO)
	how.life = DRAW_SECONDS
	how.size = 2.6
	stage.grains.stream(from, to, Vector2(12, 4), DRAW_LIFT, DRAW_SECONDS * 0.4, how)


## 駒の器の胴のまん中(画面の上の位置)。効果や矢印の行き先として使う。
static func unit_center(view: CardView) -> Vector2:
	return view.on_screen(
		Vector2(view.size.x * 0.5, CardView.FOOT_Y - CardView.BOARD_ART_SIDE * 0.5)
	)
