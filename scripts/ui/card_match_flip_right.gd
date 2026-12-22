class_name CardMatchFlipRight
extends RefCounted
## 反転権(GameDesign.md 2章)。場に出ている砂時計を敵味方問わず反転できる特殊な
## 行動回数。通常の反転(1体1ターン1回・出したターンは不可)を無視し、マナも不要。
## 先手・後手で総回数が異なり、手番差の補正を狙う。
##
## 手番の板の `MatchFlipMark` を押すところから、対象選択・適用までをこの1箇所へ集める。

var _screen: Control
var _mark: MatchFlipMark


func _init(screen: Control, mark: MatchFlipMark) -> void:
	_screen = screen
	_mark = mark
	_mark.visible = false
	_mark.pressed.connect(_on_pressed)


## 反転権のボタンの矩形。誘導対局で次に押す場所として囲む(GameDesign.md 18章)。
func button_rect() -> Rect2:
	return _screen.layout.flip_mark_rect


## 残りの粒の列(画面の上の位置)。
func dots_rect() -> Rect2:
	return _mark.get_global_transform() * _mark.dots_rect()


func _on_pressed() -> void:
	if not _screen.is_interactive():
		return
	if _screen.selection.is_flip_right():
		_screen.selection.clear()
		_screen.refresh()
		return
	if not _ready_to_use() or not _screen._tutorial.gate_flip_right_begin():
		return
	_screen.selection.begin_flip_right()
	_screen.refresh()


## 選ばれた1体へ反転権を使う。**押した枠に駒がいるかだけをここで見る**
## (`MatchState.use_flip_right()` が非公開の内部判定で最終確認する。公開メソッドの
## 数がgdlintの上限に達しているため、コインと同じく戻り値だけで成否を判断させる)。
## 使えない対象(空き枠など)を押した場合は取り消し扱いにする。
func use_at(target_side: int, slot: int) -> void:
	if _screen.state.board[target_side][slot] != null:
		_screen._perform(MatchAction.flip_right(_screen.my_side, target_side, slot))
	_screen.selection.clear()
	_screen._hide_detail()
	_screen.refresh()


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
	_mark.set_counts(
		int(state.flip_right_remaining.get(_screen.my_side, 0)),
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
