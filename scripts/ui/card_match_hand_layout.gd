class_name CardMatchHandLayout
extends RefCounted
## 手札の並べ方(GameDesign.md 9章「対局画面の手触り」)。
##
## `card_match_screen.gd` が1000行の上限に近いため、`_refresh_hand()` にあった位置計算を
## ここへ移した。**位置は代入ではなく Tween で滑らせる**(ドローで入った札に他の札が
## 場所を空ける動きを見せる)。直前まで非表示だった札(新しく配られた札)だけは
## 出所の無い移動に見えないよう即座に置く。
##
## ホバー中の札を持ち上げて両隣を外へ避け、相手の手番の間は手札全体を沈めて暗くする。
## 引いた札は山札から小さく飛び出し、膨らみながら自分の場所へ収まる(GameDesign.md 9章)。

const SLIDE_DURATION := 0.15
## カーソルを乗せた札の両隣を避ける量。
const AVOID_PX := 12.0
## 1枚離れるごとに避ける量へ掛ける割合と、これより小さい避けは動かさない下限。
const AVOID_FALLOFF := 0.5
const AVOID_MIN_PX := 1.0
## 掴んでいる間、手札に残る元の札の濃さ。
const HELD_ALPHA := 0.35
## 出さずに放した札が指の位置から手札へ弾んで戻る尺。
const RETURN_DURATION := 0.32
const AVOID_DURATION := 0.12
## 相手の手番の間、手札全体を沈める量。
const TURN_SINK := 6.0
const ACTIVE_MODULATE := Color(1, 1, 1, 1)
const INACTIVE_MODULATE := Color(0.82, 0.82, 0.85, 1.0)
## 縦の扇(GameDesign.md 9章「縦の対局画面」)。中央から1枚離れるごとの傾きと、離れた数の2乗に掛ける下げ幅。
const FAN_DEGREES := 3.0
const FAN_DROP := 4.0
## カーソルを乗せた札を持ち上げる量(拡大は `CardView` が下端を軸に掛ける)。
const HOVER_LIFT := 14.0
## 引いた札が山札から手札へ飛ぶ尺・出始めの縮尺・複数枚を引いたときの間隔。
const DRAW_FLY_DURATION := 0.36
const DRAW_START_SCALE := 0.35
const DRAW_STAGGER := 0.09
const DRAW_START_TILT := -0.35

var _screen: Control
## 直近の `apply()` が決めた、避け・沈みを含まない素の位置。
var _base_positions: Dictionary = {}
## 直前の `apply()` でその枠が表示されていたか(index基準)。
var _was_visible: Array[bool] = []
var _tweens: Dictionary = {}
## いま避けている・持ち上げている札 → その札にかけているオフセット。
var _avoid_offsets: Dictionary = {}
var _hovered_index := -1
## マリガンが開いている間は扇を隠す(`fade_fan()`)。1で見える、0で隠れる。
var _fan_alpha := 1.0
var _fan_tween: Tween
## 引いた札の出所(画面の座標)。このフレームの `apply()` で新しく現れた札だけがここから飛ぶ。
var _draw_origin := Vector2.INF
var _fly_tweens: Dictionary = {}
## 札 → いま向かわせている Tween の行き先。同じ行き先へ向かう Tween を掛け直さない
## (`apply()` は1手ごとに全札へ呼ばれ、掛け直すと弾み・首振り・飛来の途中が素の滑りに変わる)。
var _tween_targets: Dictionary = {}
var _sheen := HandHoverSheen.new()
## 掴んでいる札と、掴んだときの手札の枚数(放したときに減っていなければ出していない)。
var _held_view: CardView
var _held_count := -1


func _init(screen: Control) -> void:
	_screen = screen
	_sheen.park_in(screen)


## 手札の位置・沈み・暗さをまとめて更新する。避けている札があれば、その分だけ
## 素の位置からずらして置く(でなければ `apply()` のたびに避けが解けてしまう)。
func apply(hand: Array, my_turn: bool) -> void:
	var views: Array[CardView] = _screen._hand_views
	if _was_visible.size() != views.size():
		_was_visible.resize(views.size())
		_was_visible.fill(false)
	var count := mini(hand.size(), views.size())
	if _hovered_index >= count:
		_hovered_index = -1
		_avoid_offsets.clear()
	var layout: CardMatchLayout = _screen.layout
	var area := layout.hand_area
	# 札は下端の中央を軸に縮尺を掛けるため、見た目の幅と上端から置く位置を逆算する。
	var card := CardView.HAND_SIZE_PX
	var shown := card * layout.hand_scale
	# 扇の両端の札は傾いたぶん外へ張り出すため、その幅を除いた中へ並べる。
	var usable := area.size.x
	if layout.hand_fan and count > 1:
		var outer_tilt := deg_to_rad(FAN_DEGREES * float(count - 1) * 0.5)
		usable -= shown.y * sin(outer_tilt) * 2.0
	var step := shown.x + CardMatchLayout.HAND_GAP
	if count > 1:
		step = minf(step, (usable - shown.x) / float(count - 1))
	var width := shown.x + maxf(count - 1, 0) * step
	var start := area.position.x + (area.size.x - width) * 0.5 - (card.x - shown.x) * 0.5
	var top := layout.hand_top - (card.y - shown.y) + (0.0 if my_turn else TURN_SINK)
	var tint := ACTIVE_MODULATE if my_turn else INACTIVE_MODULATE
	var drawn := 0
	for i in views.size():
		var view := views[i]
		if i >= count:
			view.visible = false
			_was_visible[i] = false
			_avoid_offsets.erase(view)
			continue
		var base := Vector2(start + i * step, top)
		var from_middle := float(i) - float(count - 1) * 0.5
		view.pivot_offset = Vector2(CardView.HAND_SIZE_PX.x * 0.5, CardView.HAND_SIZE_PX.y)
		view.rotation = 0.0
		if layout.hand_fan:
			base.y += from_middle * from_middle * FAN_DROP
			view.rotation = deg_to_rad(from_middle * FAN_DEGREES)
		# 縦では選んだ札を上へ飛び出させ、重なった扇の最前面へ出す(GameDesign.md 9章)。
		if layout.hand_select_lift > 0.0:
			var picked: bool = _screen.selection.is_hand(i)
			view.z_index = 1 if picked else 0
			if picked:
				base.y -= layout.hand_select_lift
				view.rotation = 0.0
		_base_positions[view] = base
		var target: Vector2 = base + _offset_of(view)
		view.visible = true
		view.size = CardView.HAND_SIZE_PX
		view.modulate = Color(tint, tint.a * _fan_alpha)
		if _was_visible[i]:
			_slide(view, target)
		elif _draw_origin != Vector2.INF:
			_fly_in(view, target, drawn)
			drawn += 1
		else:
			view.position = target
		_was_visible[i] = true
	_draw_origin = Vector2.INF


## 使った札を手札から抜き、残りをその場で詰める。効果の演出が終わって手札を並べ直すまで、
## 使った札が手元に残って見えないようにするため。札の部品は列の末尾へ回す。
func take_out(index: int, hand: Array, my_turn: bool) -> void:
	var views: Array[CardView] = _screen._hand_views
	if index < 0 or index >= mini(hand.size(), views.size()):
		return
	on_left()
	var used := views[index]
	used.selected = false
	views.remove_at(index)
	_was_visible.remove_at(index)
	_screen.move_child(used, views[-1].get_index())
	views.append(used)
	_was_visible.append(false)
	var rest := hand.duplicate()
	rest.remove_at(index)
	# この手で引いた札は、手札を並べ直すときに山札から飛ばす。
	var drawn_from := _draw_origin
	apply(rest, my_turn)
	_draw_origin = drawn_from


## 次の `apply()` で新しく現れる札を、この座標(山札)から飛ばす。同じフレームのうちに
## 使われなければ捨てる(手札が満杯で引けなかった等。後で別の理由で現れた札を飛ばさない)。
func queue_draw_from(origin: Vector2) -> void:
	_draw_origin = origin
	_expire_draw_origin.call_deferred()


func _expire_draw_origin() -> void:
	_draw_origin = Vector2.INF


## 山札の位置に小さく出し、膨らみながら手札の場所へ収める。拡大は下端の中央を軸に
## 掛かるため、縮んだ札の見た目の中心が山札に重なる位置を逆算して置く。
func _fly_in(view: CardView, target: Vector2, order: int) -> void:
	var card := CardView.HAND_SIZE_PX
	var start_scale := view.base_scale * DRAW_START_SCALE
	view.position = _draw_origin - Vector2(card.x * 0.5, card.y - card.y * start_scale * 0.5)
	var rest_rotation := view.rotation
	view.rotation = DRAW_START_TILT
	view.scale = Vector2.ONE * start_scale
	view.self_modulate.a = 0.0
	var delay := order * DRAW_STAGGER
	var fly: Tween = _fly_tweens.get(view)
	if fly != null and fly.is_valid():
		fly.kill()
	fly = view.create_tween().set_parallel(true)
	fly.tween_property(view, "self_modulate:a", 1.0, DRAW_FLY_DURATION * 0.4).set_delay(delay)
	(
		fly
		. tween_property(view, "scale", Vector2.ONE * view.base_scale, DRAW_FLY_DURATION)
		. set_delay(delay)
		. set_trans(Tween.TRANS_BACK)
		. set_ease(Tween.EASE_OUT)
	)
	(
		fly
		. tween_property(view, "rotation", rest_rotation, DRAW_FLY_DURATION)
		. set_delay(delay)
		. set_trans(Tween.TRANS_CUBIC)
		. set_ease(Tween.EASE_OUT)
	)
	_fly_tweens[view] = fly
	_slide(view, target, DRAW_FLY_DURATION, delay)


## カーソルを乗せた札の両隣を外へ避ける(GameDesign.md 9章)。
func on_hovered(view: CardView) -> void:
	var views: Array[CardView] = _screen._hand_views
	var index := views.find(view)
	if index < 0 or index == _hovered_index:
		return
	_hovered_index = index
	_restore_avoided()
	_sheen.attach(view)
	_avoid_offsets[view] = Vector2(0.0, -HOVER_LIFT)
	_slide(view, _base_positions.get(view, view.position) + _offset_of(view), AVOID_DURATION)
	for j in views.size():
		if j == index or not views[j].visible:
			continue
		var amount := AVOID_PX * pow(AVOID_FALLOFF, absi(j - index) - 1)
		if amount >= AVOID_MIN_PX:
			_avoid(views[j], amount * signf(j - index))


## 掴んでいる間は手札に残る元の札を薄くする(GameDesign.md 9章)。
## 出さずに放したなら、指の位置から手札の自分の場所へ弾んで戻す。
func hold(view: CardView, held: bool) -> void:
	view.self_modulate.a = HELD_ALPHA if held else 1.0
	if held:
		_sheen.detach()
		_held_view = view
		_held_count = _held_total()
		return
	if view != _held_view:
		return
	var kept := _held_total() == _held_count
	_held_view = null
	_held_count = -1
	if kept and view.visible:
		_return_from_pointer(view)


## 手札と山札の合計。手札からも、シビルの山札の一番上からも、出せば減る。
func _held_total() -> int:
	return _screen.state.hand[_screen.my_side].size() + _screen.state.deck[_screen.my_side].size()


func _return_from_pointer(view: CardView) -> void:
	var card := CardView.HAND_SIZE_PX
	var drop := _screen.get_local_mouse_position()
	view.position = drop - Vector2(card.x * 0.5, card.y - card.y * view.base_scale * 0.5)
	var rest: Vector2 = _base_positions.get(view, view.position) + _offset_of(view)
	var tween: Tween = _tweens.get(view)
	if tween != null and tween.is_valid():
		tween.kill()
	tween = view.create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(view, "position", rest, RETURN_DURATION)
	_tweens[view] = tween
	_tween_targets[view] = rest


## 盤面の手札の扇を隠す/戻す(マリガンの暗幕の下に同じ手札が二重に見えないため)。
func fade_fan(shown: bool, duration: float) -> void:
	if _fan_tween != null and _fan_tween.is_valid():
		_fan_tween.kill()
	var goal := 1.0 if shown else 0.0
	if duration <= 0.0:
		_set_fan_alpha(goal)
		return
	_fan_tween = _screen.create_tween()
	_fan_tween.tween_method(_set_fan_alpha, _fan_alpha, goal, duration)


func _set_fan_alpha(value: float) -> void:
	_fan_alpha = value
	for view in _screen._hand_views:
		view.modulate.a = ACTIVE_MODULATE.a * value


## 出せない札を押した:その場で小さく首を振る(GameDesign.md 9章)。
func refuse(view: CardView) -> void:
	var rest: Vector2 = _base_positions.get(view, view.position) + _offset_of(view)
	var tween: Tween = _tweens.get(view)
	if tween != null and tween.is_valid():
		tween.kill()
	tween = RefuseShake.play(view, rest)
	_tweens[view] = tween
	_tween_targets[view] = rest


func on_left() -> void:
	_hovered_index = -1
	_sheen.detach()
	_restore_avoided()


## 前の対局の位置を持ち越さない(GameDesign.md 9章)。次の `apply()` は全札を即座に置く。
func reset() -> void:
	for tween in _tweens.values():
		if tween != null and tween.is_valid():
			tween.kill()
	_tweens.clear()
	_tween_targets.clear()
	_sheen.detach()
	_held_view = null
	_held_count = -1
	for view in _fly_tweens:
		var fly: Tween = _fly_tweens[view]
		if fly != null and fly.is_valid():
			fly.kill()
		if is_instance_valid(view):
			view.self_modulate.a = 1.0
			view.scale = Vector2.ONE * view.base_scale
	_fly_tweens.clear()
	_draw_origin = Vector2.INF
	_base_positions.clear()
	_avoid_offsets.clear()
	_hovered_index = -1
	_was_visible.fill(false)


func _avoid(view: CardView, offset_x: float) -> void:
	_avoid_offsets[view] = Vector2(offset_x, 0.0)
	var base: Vector2 = _base_positions.get(view, view.position)
	_slide(view, base + _offset_of(view), AVOID_DURATION)


func _offset_of(view: CardView) -> Vector2:
	return _avoid_offsets.get(view, Vector2.ZERO)


func _restore_avoided() -> void:
	for view in _avoid_offsets.keys():
		if is_instance_valid(view):
			_slide(view, _base_positions.get(view, view.position), AVOID_DURATION)
	_avoid_offsets.clear()


func _slide(
	view: CardView, target: Vector2, duration: float = SLIDE_DURATION, delay := 0.0
) -> void:
	var tween: Tween = _tweens.get(view)
	if tween != null and tween.is_valid():
		if _tween_targets.get(view) == target:
			return
		tween.kill()
	tween = view.create_tween()
	tween.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween.tween_property(view, "position", target, duration).set_delay(delay)
	_tweens[view] = tween
	_tween_targets[view] = target
