class_name CardViewStats
extends RefCounted
## 場の駒の体力と攻撃力の見せ方。画面に出す値は控えで、状態そのものは読まない
## (状態は手を打った瞬間に最後まで解決するため、演出が追いつくまで前の値を見せる)。
## 控えを合わせるのは、盤面の描き直し(`take()`)・当たった瞬間(`catch_up()`)・
## 反転が回りきったとき(`release()`)の3つ。

var health := -1
var attack := -1
## 反転の途中で、前の値を見せているか。
var held: bool:
	get:
		return _held

var _view: CardView
## 反転の途中。回りきるまで控えを動かさない。
var _held := false
## 反転の途中に届いた合わせ直し。回りきったら行う。
var _owed := false
## 引いて回している駒に、反転後の値を見せているか。
var _turned := false
var _attack_mark: CardStatMark
var _health_mark: CardStatMark


func _init(view: CardView) -> void:
	_view = view


func build() -> void:
	_attack_mark = CardStatMark.new(SandPalette.attack)
	_health_mark = CardStatMark.new(SandPalette.health)
	_view.add_child(_attack_mark)
	_view.add_child(_health_mark)


## 駒の値へ合わせる。反転の途中の駒なら、合わせずに false を返す。
func take(unit: CardInstance) -> bool:
	if unit != _view.unit:
		_held = false
		_owed = false
	if _held:
		_owed = true
		return false
	health = -1 if unit == null else unit.health
	attack = -1 if unit == null else unit.attack
	return true


## 反転の手で入れ替わった値を、回りきるまで前のまま見せる。
func hold(of: CardInstance) -> void:
	_held = _held or (of != null and of == _view.unit and health >= 0)


func release() -> void:
	_turned = false
	if not _held:
		return
	_held = false
	catch_up()
	if _owed:
		_owed = false
		_view.show_unit(_view.unit)


## 当たった瞬間。数字と砂を、いまの値へ動かす。印と一言は動かさない(`CardMatchArrivals`)。
func catch_up() -> void:
	if _held or _view.unit == null:
		return
	take(_view.unit)
	_view.shown.health = health
	_view.shown.attack = attack
	write(true)
	_view.queue_redraw()


## 手前へ引いて倒れた駒は、離す前から反転後の値を出す(2つの数字を入れ替える)。砂の量は動かさない。
func show_turned(on: bool) -> void:
	if _turned == on:
		return
	_turned = on
	write(true)


func clear() -> void:
	_held = false
	_owed = false
	_turned = false
	take(null)


func write(lively: bool) -> void:
	var delay := _view.motion.number_delay()
	_attack_mark.show_value(health if _turned else attack, lively, delay)
	_health_mark.show_value(attack if _turned else health, lively, delay)
	if not _held:
		_view.motion.pour_to(health, attack, not lively)


func place() -> void:
	var radius := CardView.STAT_RADIUS * _view.stat_scale
	_attack_mark.sharpness = _view.sharpness()
	_health_mark.sharpness = _view.sharpness()
	_attack_mark.place(at(false), radius)
	_health_mark.place(at(true), radius)


## 攻撃力=左下 / 体力=右下。足元の左右へ振り分ける(枠の中の位置)。
func at(of_health: bool) -> Vector2:
	var side := CardView.BOARD_ART_SIDE * _view.stat_spread * (1.0 if of_health else -1.0)
	var rise := CardView.STAT_RADIUS * _view.stat_scale * CardView.STAT_RAISE
	return Vector2(_view.size.x * 0.5 + side, CardView.FOOT_Y - rise)


func tone(color: Color) -> void:
	_attack_mark.modulate = color
	_health_mark.modulate = color


func hide() -> void:
	_attack_mark.hide()
	_health_mark.hide()


## 数字を引っ込める / 跳ねて出す / そのまま出す。
func tuck() -> void:
	_attack_mark.tuck()
	_health_mark.tuck()


func appear() -> void:
	if _view.stands():
		_attack_mark.appear()
		_health_mark.appear()


func settle() -> void:
	if _attack_mark == null:
		return
	_attack_mark.settle()
	_health_mark.settle()


## 反転で、2つの数字を互いの円へ弧を描いて渡す。`arcs` は攻撃力と体力の弧の高さ。
func carry(progress: float, arcs: Vector2) -> void:
	var gap := at(true).x - at(false).x
	var bow := sin(progress * PI)
	_attack_mark.carry(Vector2(gap * progress, arcs.x * bow))
	_health_mark.carry(Vector2(-gap * progress, arcs.y * bow))
