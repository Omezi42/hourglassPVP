class_name CardViewStrike
extends RefCounted
## 攻撃の演出の段取り(GameDesign.md 9章)。「引く → 突進する → 当てる → 戻る」を1本の Tween で組む。
##
## 動くのは器の層(`CardArtLayer`)だけで、くぼみ・名前・当たり判定は枠に残す。
## 位置はすべて画面の上で決め、器へ渡すときに枠の中の寸法へ直す。

const PULL_SECONDS := 0.12
const DASH_SECONDS := 0.15
const HOLD_SECONDS := 0.07
const RETURN_SECONDS := 0.26
## 同じターンの2回目以降の尺(GameDesign.md 9章)。
const QUICK_SCALE := 0.6
## 引く量と傾き。突進で前へ倒れる傾き。
const PULL_BACK := 16.0
const PULL_LEAN := 0.10
const DASH_LEAN := 0.20
## 対象の足元から見た、止まる足元の位置。上へ攻めるときは手前(下)、下へ攻めるときは奥(上)。
const STOP_SIDE := 46.0
const STOP_BELOW := 26.0
const STOP_ABOVE := -22.0
## 手番の板を跳び越える高さと、跳び始める手前の幅。
const HOP := 34.0
const HOP_ROOM := 36.0
const RETURN_ARC := 40.0
## 轍・舞う砂・当たったときに散る砂。
const GROOVE_STEPS := 10
const DASH_GRAINS := 46
const HIT_GRAINS := 80
const HIT_SPREAD := Vector2(520.0, 460.0)
const HIT_THROW := Vector2(300.0, -160.0)
const BACK_RIPPLE := 84.0
## 渡っているあいだ、器だけを手前の駒より上に描く。
const STRIKE_Z := 20

var _view: CardView
var _tween: Tween
var _home := Vector2.ZERO
var _zoom := 1.0
## 進む向き(左右)。
var _side := 1.0
## 散らす砂の色。当たる前に駒が場を離れることがあるため、攻め始めに控える。
var _colors: Array = []


func _init(p_view: CardView) -> void:
	_view = p_view


## `target` は狙う相手の足元、`through` は貫通で抜けた先(無ければ `Vector2.INF`)。どちらも画面の上の位置。
func play(target: Vector2, quick: bool, through: Vector2) -> void:
	if _view.mode != CardView.Mode.BOARD or not _view.stands():
		_view.strike_impact.emit()
		_view.strike_finished.emit()
		return
	stop()
	_home = _view.motion.foot()
	_zoom = _view.host_scale() * _view.base_scale
	_side = signf(target.x - _home.x)
	if is_zero_approx(_side):
		_side = 1.0
	var rate := QUICK_SCALE if quick else 1.0
	var stop_at := _stop_foot(target)
	var toward := (stop_at - _home).normalized()
	var pulled := _home - toward * PULL_BACK * _zoom
	_colors = CardUnitFx.sand_colors(_view.card)
	_view.motion.beat.emit(CardUnitFx.Beat.RUN, int(quick))
	_view.striking = true
	_view.art_layer.z_index = STRIKE_Z
	_view.stats.tuck()
	_tween = _view.create_tween()
	_tween.tween_method(_pull.bind(pulled), 0.0, 1.0, PULL_SECONDS * rate)
	_tween.tween_callback(_leave_marks.bind(pulled, stop_at, DASH_SECONDS * rate))
	_tween.tween_method(_dash.bind(pulled, stop_at), 0.0, 1.0, DASH_SECONDS * rate)
	_tween.tween_callback(_hit.bind(stop_at, toward))
	_tween.tween_interval(HOLD_SECONDS * rate)
	var last := stop_at
	if through.is_finite():
		last = _stop_foot(through)
		_tween.tween_callback(_leave_marks.bind(stop_at, last, DASH_SECONDS * rate))
		_tween.tween_method(_dash.bind(stop_at, last), 0.0, 1.0, DASH_SECONDS * rate)
		_tween.tween_callback(_hit.bind(last, (last - stop_at).normalized()))
		_tween.tween_interval(HOLD_SECONDS * rate)
	_tween.tween_method(_return.bind(last), 0.0, 1.0, RETURN_SECONDS * rate)
	_tween.tween_callback(_finish)


## 途中で止める(次の対局へ持ち越さない)。
func stop() -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_view.art_layer.z_index = 0
	_view.striking = false


func _stop_foot(target: Vector2) -> Vector2:
	var ahead := STOP_BELOW if target.y < _home.y else STOP_ABOVE
	return target + Vector2(-_side * STOP_SIDE, ahead) * _zoom


func _pull(k: float, pulled: Vector2) -> void:
	var eased := sin(k * PI * 0.5)
	_pose(_home.lerp(pulled, eased), -_side * PULL_LEAN * eased)


func _dash(k: float, from: Vector2, to: Vector2) -> void:
	_pose(_path(k * k, from, to), _side * lerpf(-PULL_LEAN, DASH_LEAN, k))


func _return(k: float, from: Vector2) -> void:
	var eased := smoothstep(0.0, 1.0, k)
	var at := from.lerp(_home, eased) - Vector2(0.0, RETURN_ARC * _zoom * sin(k * PI))
	_pose(at, _side * DASH_LEAN * (1.0 - eased))


## 砂の上を滑り、手番の板の所だけ跳び越える。
func _path(k: float, from: Vector2, to: Vector2) -> Vector2:
	var at := from.lerp(to, k)
	return at - Vector2(0.0, _hop(at.y))


func _hop(y: float) -> float:
	if _view.stage == null:
		return 0.0
	var rail := CardMatchLayout.current().rail_rect
	var top := rail.position.y - HOP_ROOM
	var bottom := rail.end.y + HOP_ROOM
	if y <= top or y >= bottom:
		return 0.0
	return HOP * _zoom * sin((y - top) / (bottom - top) * PI)


func _pose(foot: Vector2, angle: float) -> void:
	_view.art_layer.pose((foot - _home) / _zoom, angle)


## 突進の始まりに、通る道の砂と轍をまとめて置く。
func _leave_marks(from: Vector2, to: Vector2, seconds: float) -> void:
	var stage := _view.stage
	if stage == null:
		return
	var how := _view.motion.dust(DASH_GRAINS, Vector2(22.0, 4.0), Vector2(0.0, -70.0))
	how.spread = Vector2(160.0, 90.0)
	how.life = 0.4
	how.gravity = 700.0
	stage.grains.trail(seconds, func(k: float) -> Vector2: return _path(k * k, from, to), how)
	var run := PackedVector2Array()
	var under: SandGround = null
	for i in GROOVE_STEPS + 1:
		var at := from.lerp(to, i / float(GROOVE_STEPS))
		var ground := stage.ground_at(at.y)
		# 跳んでいるあいだと、面が替わる所では轍が途切れる。
		if _hop(at.y) > 0.0 or (under != null and ground != under):
			stage.traces.groove(under, run, _zoom)
			run = PackedVector2Array()
		if _hop(at.y) <= 0.0:
			run.append(at)
			under = ground
	stage.traces.groove(under, run, _zoom)


func _hit(at: Vector2, toward: Vector2) -> void:
	var how := _view.motion.dust(
		HIT_GRAINS, Vector2(20.0, 26.0), Vector2(toward.x * HIT_THROW.x, HIT_THROW.y)
	)
	if how != null:
		how.colors = _colors + how.colors
		how.spread = HIT_SPREAD
		how.life = 0.5
		var tall := CardView.BOARD_ART_SIDE * _zoom
		_view.stage.grains.burst(at + Vector2(_side * 24.0 * _zoom, -tall * 0.4), how)
	_view.strike_impact.emit()


func _finish() -> void:
	_view.art_layer.pose(Vector2.ZERO, 0.0)
	_view.art_layer.z_index = 0
	_view.striking = false
	if _view.stands():
		_view.motion.beat.emit(CardUnitFx.Beat.SETTLE, 0)
		_view.motion.ripple(BACK_RIPPLE, 0.4)
		_view.stats.appear()
	_view.strike_finished.emit()
