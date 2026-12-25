class_name GuideBoard
extends MatchPane
## 覚える画面で見せる、止めた対局画面(GameDesign.md 16章・20章 / Architecture.md 10.6節)。選んだ所だけを明るく残し、
## そこへ寄る。
##
## 説明のための絵は別に描かない。光らせる場所も本物の部品から読むので、対局画面の配置を替えても食い違わない。

const OWN_NAME := "あなた"
const FOE_NAME := "相手"
const FRAME := 2.5
const FRAME_CORNER := 6.0
## 光らせる所のまわりに残す幅。
const REACH := 5.0
const FOCUS_MARGIN := 46.0
const CLEAR_SECONDS := 0.10
const MOVE_SECONDS := 0.36
const DARK_SECONDS := 0.16
## 横に引いて次の所へ移る間、暗さがひいている割合(真ん中からの幅)と、寄る先が動く割合。
const LEAN_CLEAR := Vector2(0.2, 0.5)
const LEAN_MOVE := Vector2(0.1, 0.9)
## 駒の矩形。足元から見た、器の幅の半分と頭の高さ。
const PIECE_HALF := 62.0
const PIECE_TALL := 160.0
## 予測と反転のボタンを見せる駒。
const ACTOR_SLOT := 4
const TARGET_SLOT := 3

## まわりの暗さ。
var dim := 0.62
## 寄る上限(対局画面を等倍で見せるときを1とした大きさ)。
var closest := 1.15
var _scene: GuideScene
var _key := ""
## いま組んである局面。向きや色が替わったら組み直す。
var _shown: GuideScene
var _shown_portrait := false
var _holes: Array[Rect2] = []
var _shade := PaintedShape.new(_paint_shade)
var _camera := Rect2()
var _tween: Tween
## 横に引いて移っていく先の所。引いていなければ空。引いている間は字を焼き直さない(焼くコマは重く、指が引っかかるため)。
var _lean_to := ""
## 所の名前ごとの、光らせる矩形。引いている間だけ持つ。
var _spots := {}


func _ready() -> void:
	super()
	_shade.z_index = 1
	_viewport.add_child(_shade)


## 局面 `scene` の、`key` の所を見せる。`moving` なら、いま見ている所から寄っていく。
func show_part(scene: GuideScene, key: String, moving: bool) -> void:
	_scene = scene
	_key = key
	_apply(moving)


## 横に引いている間の姿。`from` の所から `to` の所へ、`share`(0〜1)だけ移る。
func lean(from: String, to: String, share: float) -> void:
	if _screen == null or _shown != _scene:
		return
	if _tween != null and _tween.is_valid():
		_tween.kill()
	var here := _close_up(_spot(from))
	var there := _close_up(_spot(to))
	var key := to if share > 0.5 else from
	if key != _key:
		_key = key
		_pose_for(key)
	_holes = _spot(key)
	_lean_to = to
	_shade.modulate.a = smoothstep(LEAN_CLEAR.x, LEAN_CLEAR.y, absf(share - 0.5))
	_travel(smoothstep(LEAN_MOVE.x, LEAN_MOVE.y, share), here, there)
	_shade.repaint()


## 横に引いた動きが終わった。`key` の所で落ち着く。
func land(key: String) -> void:
	_lean_to = ""
	_spots.clear()
	_key = key
	if _screen == null or _shown != _scene:
		return
	_pose_for(key)
	_go(_region(key), false)


func _spot(key: String) -> Array[Rect2]:
	if not _spots.has(key):
		_pose_for(key)
		_spots[key] = _region(key)
		_pose_for(_key)
	return _spots[key]


func _busy() -> bool:
	return _scene != null


## 枠と同じ形で、対局画面の幅いっぱいを見せる(縦の対局画面を横長の枠に入れると、上下は寄る先に合わせて動く)。
func _crop() -> Rect2:
	var whole: Vector2 = _layout().screen_size
	return Rect2(Vector2.ZERO, Vector2(whole.x, minf(whole.y, whole.x * size.y / size.x)))


func _whole() -> Rect2:
	return Rect2(Vector2.ZERO, _layout().screen_size)


func _sync_updates() -> void:
	super()
	# 画面が出る知らせの最中は木へ部品を足せないので、対局画面を作るのを後ろへずらす。
	if _busy() and is_visible_in_tree():
		_apply.call_deferred(false)


func _fit() -> void:
	super()
	if _screen != null:
		_look(_camera if _camera.has_area() else _crop())


func _apply(moving: bool) -> void:
	if not is_node_ready() or not is_visible_in_tree():
		return
	var portrait := ScreenOrientation.is_portrait()
	if _shown == _scene and _shown_portrait == portrait and _screen != null and not moving:
		if _holes == _region(_key):
			return
	_ensure_screen()
	_turn()
	if _shown != _scene or _shown_portrait != portrait:
		_shown = _scene
		_shown_portrait = portrait
		_camera = Rect2()
		_lay()
	_pose_for(_key)
	_go(_region(_key), moving and _camera.has_area())


## 局面を組む。盤面を動かす時計は止めたまま、操作できる番の姿にする。
func _lay() -> void:
	_begin()
	_scene.pour_into(_screen.state, _screen.my_side)
	_screen._adopt_hp()
	_screen._hand.reset()
	_screen._interactive = true
	_screen._own_bar.display_name = OWN_NAME
	_screen._foe_bar.display_name = FOE_NAME
	_screen.set_process(false)


## 予測の数字と反転のボタンは、その話のときだけ出す。
func _pose_for(key: String) -> void:
	var selection: CardMatchSelection = _screen.selection
	selection.clear()
	if key == "preview" or key == "actions":
		selection.select_board(ACTOR_SLOT)
		selection.hover_target = TARGET_SLOT
	_screen.refresh()
	if _scene.seconds >= 0.0:
		_screen._clock_dial.set_time(_scene.seconds, MatchClock.DEFAULT_TURN_SECONDS, true)


# --- 光らせる所 -----------------------------------------------------------


func _region(key: String) -> Array[Rect2]:
	var layout: CardMatchLayout = _layout()
	var found: Array[Rect2] = []
	match key:
		"bars":
			found = _bars(layout)
		"board":
			var table := layout.table_rect
			var rail := layout.rail_rect
			var top := table.position.y
			found = [
				Rect2(table.position, Vector2(table.size.x, rail.position.y - top)),
				Rect2(table.position.x, rail.end.y, table.size.x, table.end.y - rail.end.y),
			]
		"hand":
			var hand: CardMatchHand = _screen._hand
			var whole := hand.rect_of(0)
			for i in range(1, hand.cards.size()):
				whole = whole.merge(hand.rect_of(i))
			found = [whole]
		"unit":
			found = [_piece(true, ACTOR_SLOT)]
		"art":
			found = [_piece(false, 1), _piece(false, 2), _piece(false, 3)]
		"keywords":
			found = [_piece(true, 1), _piece(false, 4)]
		"states":
			found = [_piece(true, 2), _piece(true, 3), _piece(true, 4)]
		"preview":
			found = [_piece(true, ACTOR_SLOT), _piece(false, TARGET_SLOT)]
		"actions":
			var flip: SandSlab = _screen._flip_button
			found = [
				layout.rail_rect.grow(-REACH), Rect2(flip.position, flip.size), layout.menu_rect
			]
		"foe_hp":
			found = [_screen._geometry.hp_bar_global_rect(MatchState.other_side(_screen.my_side))]
		"coin":
			found = [layout.coin_rect]
	return found


func _bars(layout: CardMatchLayout) -> Array[Rect2]:
	var foe := MatchBandPlan.foe(layout.portrait).area.grow(-REACH)
	var own := MatchBandPlan.own(layout.portrait).area.grow(-REACH)
	if layout.portrait:
		return [foe, own]
	# 横の自分の帯は、手札の左と右に分かれている。
	var hand := layout.hand_area
	return [
		foe,
		Rect2(own.position, Vector2(hand.position.x - own.position.x, own.size.y)),
		Rect2(
			Vector2(hand.end.x, own.position.y),
			Vector2(own.end.x - hand.end.x, layout.menu_rect.position.y - own.position.y - REACH)
		),
	]


func _piece(own: bool, slot: int) -> Rect2:
	var view: CardView = _screen._own_slots[slot] if own else _screen._foe_slots[slot]
	var foot := view.on_screen(Vector2(view.size.x * 0.5, CardView.FOOT_Y))
	var below := view.on_screen(Vector2(0.0, CardViewText.labels_bottom(view))).y
	var unit := view.base_scale
	var top := foot.y - PIECE_TALL * unit
	return Rect2(foot.x - PIECE_HALF * unit, top, PIECE_HALF * unit * 2.0, below - top)


# --- 寄る ---------------------------------------------------------------


## 暗さがひいて、寄ってから、新しい所を残して暗くなる。
func _go(holes: Array[Rect2], moving: bool) -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()
	var goal := _close_up(holes)
	if not moving:
		_holes = holes
		_shade.modulate.a = 1.0
		_look(goal)
		return
	var from := _camera
	_sharpen(minf(from.size.x, goal.size.x))
	_tween = create_tween()
	_tween.tween_property(_shade, "modulate:a", 0.0, CLEAR_SECONDS)
	if not from.is_equal_approx(goal):
		(
			_tween
			. tween_method(_travel.bind(from, goal), 0.0, 1.0, MOVE_SECONDS)
			. set_trans(Tween.TRANS_CUBIC)
			. set_ease(Tween.EASE_IN_OUT)
		)
	_tween.tween_callback(_darken.bind(holes))
	_tween.tween_property(_shade, "modulate:a", 1.0, DARK_SECONDS)


func _darken(holes: Array[Rect2]) -> void:
	_holes = holes
	_shade.repaint()


## 光らせる所を全部含む、枠と同じ形の矩形。
func _close_up(holes: Array[Rect2]) -> Rect2:
	var whole := _whole()
	var shape := _crop().size
	if holes.is_empty():
		return _crop()
	var wanted := holes[0]
	for hole in holes:
		wanted = wanted.merge(hole)
	wanted = wanted.grow(FOCUS_MARGIN)
	var share := maxf(wanted.size.x / shape.x, wanted.size.y / shape.y)
	share = clampf(share, minf(size.x / shape.x / closest, 1.0), 1.0)
	var seen := shape * share
	var at := wanted.get_center() - seen * 0.5
	return Rect2(at.clamp(whole.position, whole.end - seen), seen)


func _travel(k: float, from: Rect2, goal: Rect2) -> void:
	_look(Rect2(from.position.lerp(goal.position, k), from.size.lerp(goal.size, k)))


func _look(area: Rect2) -> void:
	if _screen == null:
		return
	_camera = area
	var zoom := _crop().size.x / area.size.x
	_viewport.canvas_transform = Transform2D(0.0, Vector2.ONE * zoom, 0.0, -area.position * zoom)
	if _lean_to.is_empty() and (_tween == null or not _tween.is_running()):
		_sharpen(area.size.x)
		_shade.repaint()


## 寄ったときの大きさで字を焼く。動いているあいだは変えない(コマごとに焼き直さないため)。
func _sharpen(seen: float) -> void:
	_viewport.oversampling_override = _viewport.size.x / seen


func _paint_shade(shape: PaintedShape) -> void:
	if _screen == null:
		return
	var whole := _whole()
	var ci := shape.get_canvas_item()
	var night := Color(SandPalette.today().plate_low, dim)
	var lit: Array[Rect2] = []
	for hole in _holes:
		lit.append(hole.grow(REACH).intersection(whole))
	for cell in _around(whole, lit):
		RenderingServer.canvas_item_add_rect(ci, cell, night)
	var line := FRAME * _camera.size.x / size.x
	for hole in lit:
		shape.draw_rect(hole.grow(-line * 0.5), SandPalette.today().accent, false, line)


## `whole` から `holes` をくりぬいた残りを、重ならない矩形に分ける。
static func _around(whole: Rect2, holes: Array[Rect2]) -> Array[Rect2]:
	var ys: Array[float] = [whole.position.y, whole.end.y]
	for hole in holes:
		ys.append(hole.position.y)
		ys.append(hole.end.y)
	ys.sort()
	var cells: Array[Rect2] = []
	for i in ys.size() - 1:
		var tall := ys[i + 1] - ys[i]
		if tall <= 0.0:
			continue
		var crossing := holes.filter(
			func(hole: Rect2) -> bool: return hole.position.y <= ys[i] and hole.end.y >= ys[i + 1]
		)
		crossing.sort_custom(func(a: Rect2, b: Rect2) -> bool: return a.position.x < b.position.x)
		var x := whole.position.x
		for hole: Rect2 in crossing:
			if hole.position.x > x:
				cells.append(Rect2(x, ys[i], hole.position.x - x, tall))
			x = maxf(x, hole.end.x)
		if x < whole.end.x:
			cells.append(Rect2(x, ys[i], whole.end.x - x, tall))
	return cells
