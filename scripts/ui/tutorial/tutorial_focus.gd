class_name TutorialFocus
extends RefCounted
## 誘導対局で示す場所(GameDesign.md 18章)。いま押す所と、いま話題にしている数字と、指の通り道を、
## 台本の1手から対局画面の座標へ写す。いつ示すか(説明を読んでいる間か)は `CardMatchTutorial` が決める。

## 引いて反転する距離(駒の足元から手前へ)と、引き始める高さ。器の枠の中の寸法。
const FLIP_PULL := 74.0
const FLIP_GRIP := 74.0
## 札を置いてほしいくぼみ。ほかの空いたくぼみへ置いてもよい。
const PLAY_SLOT := 2

var _screen: Control
var _state: MatchState
var _my_side: int
## 台本の参照名 → 盤面の枠(`TutorialMoves.slot_of()`)。
var _slot_of: Callable


## 示す場所1つ。
class Spot:
	extends RefCounted
	enum Kind {
		## 場の駒・くぼみの足元の輪。
		FOOT,
		## 札・板・体力の溝を囲む線。
		FACE,
		## 斜めの左辺を持つ「ターン終了」。
		TURN_END,
		## 話題の数字(丸 / 横に長いもの)。
		ROUND,
		LINE,
	}
	var kind := Kind.FACE
	var center := Vector2.ZERO
	var size := Vector2.ZERO
	var turn := 0.0

	static func over(rect: Rect2, as_kind := Kind.FACE) -> Spot:
		var made := Spot.new()
		made.kind = as_kind
		made.center = rect.get_center()
		made.size = rect.size
		return made


func _init(screen: Control, state: MatchState, my_side: int, slot_of: Callable) -> void:
	_screen = screen
	_state = state
	_my_side = my_side
	_slot_of = slot_of


## 台本の手が求める、いま押す所。
func action_spots(step: Dictionary) -> Array[Spot]:
	var found: Array[Spot] = []
	match str(step.get("kind", "")):
		"play":
			var pit := _free_slot()
			var card := _hand_card(step)
			if _screen.selection.is_hand_selection() and pit >= 0:
				found.append(_foot(_my_side, pit))
			elif card != null and card.melt <= 0.0:
				found.append(_card_spot(card))
		"end_turn":
			found.append(Spot.over(_screen._geometry.end_turn_button_rect(), Spot.Kind.TURN_END))
		"attack":
			found.append_array(_attack_spots(step))
		"flip":
			# 引かずに押して「反転」の板が出たら、その板を示す。
			var slot := _own_slot(step)
			if _flip_plank_open():
				found.append(Spot.over(_screen._flip_button.get_global_rect()))
			elif slot >= 0:
				found.append(_foot(_my_side, slot))
		"flip_right":
			# 反転権の板を押す前は板を、押した後は対象の駒を示す(攻撃の手と同じ2段階)。
			var target := _flip_right_target(step)
			if not _screen.selection.is_flip_right():
				found.append(Spot.over(_screen._flip_right.button_rect()))
			elif target.y >= 0:
				found.append(_foot(target.x, target.y))
	return found


## 指の通り道(始まりと終わり)。引く操作・運ぶ操作の無い手では空。
func way(step: Dictionary) -> PackedVector2Array:
	match str(step.get("kind", "")):
		"play":
			var card := _hand_card(step)
			var pit := _free_slot()
			if card != null and pit >= 0:
				return [card.position, _foot(_my_side, pit).center]
		"attack":
			var slot := _own_slot(step)
			if slot >= 0:
				return [_middle(_my_side, slot), _attack_goal(step)]
		"flip":
			var slot := _own_slot(step)
			if slot >= 0 and not _flip_plank_open():
				var view: CardView = _screen.view_at(_my_side, slot)
				var foot := Vector2(view.size.x * 0.5, CardView.FOOT_Y)
				return [
					view.on_screen(foot - Vector2(0.0, FLIP_GRIP)),
					view.on_screen(foot + Vector2(0.0, FLIP_PULL)),
				]
		"flip_right":
			var target := _flip_right_target(step)
			if target.y >= 0:
				return [_screen._flip_right.dots_rect().get_center(), _middle(target.x, target.y)]
	return []


## 説明が話題にしている数字と駒(GameDesign.md 18章)。
func topic_spots(step: Dictionary) -> Array[Spot]:
	var found: Array[Spot] = []
	var geometry: CardMatchGeometry = _screen._geometry
	var topic := str(step.get("topic", ""))
	var foe := MatchState.other_side(_my_side)
	if topic == "foe_hp":
		found.append(Spot.over(geometry.hp_bar_global_rect(foe), Spot.Kind.LINE))
		return found
	for side: int in [_my_side, foe]:
		var slot: int = _slot_of.call(side, str(step.get("topic_ref", "")))
		if slot < 0:
			continue
		if topic == "guard":
			found.append(_foot(side, slot))
			continue
		for rect in geometry.unit_stat_rects(side, slot):
			found.append(Spot.over(rect, Spot.Kind.ROUND))
	return found


func _flip_plank_open() -> bool:
	return _screen._flip_button.visible


## 攻撃の手は2段階で示す。自分の駒を選ぶ前は台本の駒を、選んだ後は殴る相手(駒か本体の体力)を示し、
## 次に押す場所へ視線を運ぶ。
func _attack_spots(step: Dictionary) -> Array[Spot]:
	var actor := _own_slot(step)
	if actor < 0:
		return []
	var chosen: CardMatchSelection = _screen.selection
	if not chosen.is_board_selection() or chosen.slot != actor:
		return [_foot(_my_side, actor)]
	var foe := MatchState.other_side(_my_side)
	if str(step.get("target_kind", "")) == "face":
		return [Spot.over(_screen._geometry.hp_target_global_rect(foe))]
	var target := _foe_slot(step)
	return [_foot(foe, target)] if target >= 0 else []


func _attack_goal(step: Dictionary) -> Vector2:
	var foe := MatchState.other_side(_my_side)
	var target := _foe_slot(step)
	if str(step.get("target_kind", "")) == "face" or target < 0:
		return _screen._geometry.hp_bar_global_rect(foe).get_center()
	return _middle(foe, target)


## 反転権で返す駒の、側と枠。
func _flip_right_target(step: Dictionary) -> Vector2i:
	var own := str(step.get("target_side", "")) == "own"
	var side := _my_side if own else MatchState.other_side(_my_side)
	return Vector2i(side, _slot_of.call(side, str(step.get("target_ref", ""))))


func _own_slot(step: Dictionary) -> int:
	return _slot_of.call(_my_side, str(step.get("actor_ref", "")))


func _foe_slot(step: Dictionary) -> int:
	return _slot_of.call(MatchState.other_side(_my_side), str(step.get("target_ref", "")))


func _free_slot() -> int:
	var row: Array = _state.board[_my_side]
	return PLAY_SLOT if row[PLAY_SLOT] == null else row.find(null)


func _hand_card(step: Dictionary) -> HandCard:
	var hand: Array = _state.hand[_my_side]
	for i in hand.size():
		if (hand[i] as CardData).id == str(step.get("card_id", "")):
			return _screen._hand.cards[i] if i < _screen._hand.cards.size() else null
	return null


func _card_spot(card: HandCard) -> Spot:
	var made := Spot.over(card.rect())
	made.turn = card.rotation
	return made


func _foot(side: int, slot: int) -> Spot:
	var view: CardView = _screen.view_at(side, slot)
	var made := Spot.new()
	made.kind = Spot.Kind.FOOT
	made.center = view.on_screen(
		Vector2(view.size.x * 0.5, CardView.FOOT_Y - CardViewPaint.GROUND_RAISE)
	)
	made.size = CardView.HOLLOW_RADIUS * 2.0 * view.base_scale
	return made


## 駒の器の中ほど。
func _middle(side: int, slot: int) -> Vector2:
	return CardFlipBeam.unit_center(_screen.view_at(side, slot))
