class_name CardMatchFlipRight
extends RefCounted
## 反転権(GameDesign.md 2章・9章「操作」)。場に出ている砂時計を敵味方問わず反転できる特殊な
## 行動回数。通常の反転(1体1ターン1回・出したターンは不可)を無視し、マナも不要。
## 先手・後手で総回数が異なり、手番差の補正を狙う。
##
## 手番の板の粒(`MatchFlipMark`)をつまんで駒へ落とすか、板を押してから駒を押す。

## つまんだ粒。明るさの違う円を重ねる(半径, 濃さ)。
const GRAIN: Array[Vector2] = [Vector2(17.0, 0.18), Vector2(11.0, 0.35), Vector2(6.5, 1.0)]
const PINCH_SLACK := 10.0
const FOLLOW := 36.0

## 手番の板の粒。
var mark: MatchFlipMark:
	get:
		return _mark

var _screen: Control
var _mark: MatchFlipMark
var _grain := PaintedShape.new(_paint_grain)
var _pressing := false
var _press_at := Vector2.ZERO
var _under := {}


func _init(screen: Control, mark: MatchFlipMark) -> void:
	_screen = screen
	_mark = mark
	_mark.visible = false
	_mark.pressed.connect(_on_pressed)
	_mark.button_down.connect(_on_down)
	_mark.button_up.connect(_on_up)
	_grain.visible = false


## つまんだ粒を載せる層(駒より手前)。
func add_grain() -> void:
	_screen.add_child(_grain)


## 反転権のボタンの矩形。誘導対局で次に押す場所として囲む(GameDesign.md 18章)。
func button_rect() -> Rect2:
	return _screen.layout.flip_mark_rect


## 残りの粒の列(画面の上の位置)。
func dots_rect() -> Rect2:
	return _mark.get_global_transform() * _mark.dots_rect()


func _on_pressed() -> void:
	if not _screen.is_interactive() or pinching():
		return
	if _screen.selection.is_flip_right():
		_screen.selection.clear()
		_screen.refresh()
		return
	if not _ready_to_use() or not _screen._tutorial.gate_flip_right_begin():
		return
	_screen.selection.begin_flip_right()
	_screen.refresh()


# --- 粒をつまむ -----------------------------------------------------------


## 粒を指に付けて運んでいる最中か。
func pinching() -> bool:
	return _screen.selection.is_flip_right() and _screen.selection.carried


func _on_down() -> void:
	_pressing = true
	_press_at = _screen._gesture.pointer


func _on_up() -> void:
	_pressing = false
	if not pinching():
		return
	var target := _under
	_point_at({})
	_grain.visible = false
	if not target.is_empty() and _screen._tutorial.gate_flip_right_target(target.side, target.slot):
		_screen._stage.puff(_screen.view_at(target.side, target.slot).motion.foot())
		use_at(target.side, target.slot)
		return
	_screen._gesture.put_back()


func tick(delta: float) -> void:
	var at: Vector2 = _screen._gesture.pointer
	if not pinching():
		_grain.visible = false
		if not _pressing or at.distance_to(_press_at) < PINCH_SLACK or button_rect().has_point(at):
			return
		_pressing = false
		if not _ready_to_use() or not _screen._tutorial.gate_flip_right_begin():
			return
		_screen.selection.begin_flip_right(true)
		_screen.refresh()
		SoundBank.play(SoundBank.Sfx.BUTTON)
		_grain.position = _press_at
		_grain.visible = true
	_grain.position = _grain.position.lerp(at, 1.0 - exp(-FOLLOW * delta))
	_point_at(_screen._gesture.unit_at(at))


## 粒を重ねた駒が身構え、反転後の体力が予測に出る。
func _point_at(target: Dictionary) -> void:
	if target == _under:
		return
	_under = target
	_screen._targets.on_left()
	_screen._forecast.clear()
	if target.is_empty():
		return
	CardMatchGesture.buzz(CardMatchGesture.BUZZ_GRAB)
	SoundBank.play(SoundBank.Sfx.HOVER)
	(_screen.view_at(target.side, target.slot) as CardView).brace = true
	_screen._forecast.show_flip(target.side, target.slot)


func _paint_grain(shape: PaintedShape) -> void:
	var tone := SandPalette.today().accent
	for ring in GRAIN:
		var circle := UiKit.ellipse(Vector2.ZERO, Vector2.ONE * ring.x)
		UiKit.fill(shape.get_canvas_item(), circle, Color(tone, ring.y))


# --- 使う -----------------------------------------------------------------


## 選ばれた1体へ反転権を使う。**押した枠に駒がいるかだけをここで見る**
## (`MatchState.use_flip_right()` が非公開の内部判定で最終確認する。公開メソッドの
## 数がgdlintの上限に達しているため、コインと同じく戻り値だけで成否を判断させる)。
## 使えない対象(空き枠など)を押した場合は取り消し扱いにする。
func use_at(target_side: int, slot: int) -> void:
	_screen.selection.clear()
	_screen._reader.hide_now()
	if _screen.state.board[target_side][slot] == null:
		_screen.refresh()
		return
	# `refresh()` は重ねて呼ばない(`CardMatchTouch.attack()` と同じ理由)。
	_screen._perform(MatchAction.flip_right(_screen.my_side, target_side, slot))


func _ready_to_use() -> bool:
	var state: MatchState = _screen.state
	if state == null or state.is_match_over() or state.current_turn != _screen.my_side:
		return false
	if CardSealEffects.flip_locked(state, _screen.my_side):
		return false
	return int(state.flip_right_remaining.get(_screen.my_side, 0)) > 0


## 粒は再生でも見る側の情報として出す。押せるのは自分が指す対局だけ。
func refresh() -> void:
	var state: MatchState = _screen.state
	_mark.visible = state != null
	if state == null:
		return
	var foe := MatchState.other_side(_screen.my_side)
	# つまんだ粒は、列から抜けて見える。
	_mark.set_counts(
		int(state.flip_right_remaining.get(_screen.my_side, 0)) - int(pinching()),
		_total_for(state, _screen.my_side),
		int(state.flip_right_remaining.get(foe, 0)),
		_total_for(state, foe)
	)
	_mark.armed = _screen.selection.is_flip_right()
	_mark.disabled = not _mark.armed and not (_screen.is_interactive() and _ready_to_use())


## 先手・後手で総回数が異なる(GameDesign.md 2章)ため、`state.first_side`から
## その側の総量を引く。
func _total_for(state: MatchState, side: int) -> int:
	if side == state.first_side:
		return MatchState.FLIP_RIGHT_FIRST
	return MatchState.FLIP_RIGHT_SECOND
