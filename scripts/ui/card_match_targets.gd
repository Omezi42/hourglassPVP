class_name CardMatchTargets
extends RefCounted
## 選んでいるものに応じて、置ける枠・殴れる相手を光らせ、戦闘の予測を出す
## (GameDesign.md 9章)。
##
## `card_match_screen.gd` が1000行の上限に達しているため切り出した。
## 対局画面の状態(選択・盤面の表示)を読むだけで、自分では何も持たない。

## 手番の板へ出す案内(見出しと添え字)。
const PICK_ANY := ["対象を選ぶ", "他を押すと取消"]
const PICK_FOE := ["相手を選ぶ", "他を押すと取消"]
const PICK_ALLY := ["味方を選ぶ", "他を押すと戻る"]
const PICK_ATTACKER := ["攻撃する側を選ぶ", "他を押すと取消"]
const PICK_ATTACKED := ["攻撃先を選ぶ", "他を押すと戻る"]
const PICK_AGAIN := ["対象を選ぶ", "ターン終了で決定"]

## 2段の対象選択の2段目(GameDesign.md 9章)。
var ally: CardMatchAllyPick

var _screen: Control


func _init(screen: Control) -> void:
	_screen = screen
	ally = CardMatchAllyPick.new(screen)


func refresh() -> void:
	var state: MatchState = _screen.state
	var selection: CardMatchSelection = _screen.selection
	var my_side: int = _screen.my_side
	var foe := MatchState.other_side(my_side)
	_screen.foe_bar.targetable = false
	# 対象選択が終わったら(=ここで光りが組み直されるとき)身構えも必ず戻す
	# (GameDesign.md 9章「対局画面の手触り」)。
	_clear_brace()
	ally.sync()
	_screen._turn_pick.sync()
	_light(state, selection, my_side, foe)
	_screen._forecast.restore()


## いま出す案内。札や粒を指に付けている間は「押す」操作が無いため出さない(空)。
func prompt() -> Array:
	var selection: CardMatchSelection = _screen.selection
	if selection.carried:
		return []
	if selection.is_turn_end():
		return PICK_AGAIN if _screen._turn_pick.has_chosen() else PICK_ANY
	if selection.is_flip_right():
		return PICK_ANY
	return _card_prompt(selection.is_ally_stage()) if selection.is_targeting() else []


func _card_prompt(second: bool) -> Array:
	var card := ally.card()
	if card == null or not CardMatchEffectTarget.needs_second_pick(card):
		return PICK_ANY
	if CardMatchEffectTarget.picks_foe_pair(card):
		return PICK_ATTACKED if second else PICK_ATTACKER
	return PICK_ALLY if second else PICK_FOE


## 持っている札の下で、光る枠だけを組み直す(`CardMatchGesture`)。
func relight() -> void:
	var landing: int = _screen.selection.landing
	for slot in MatchState.BOARD_SIZE:
		var empty: bool = _screen.state.board[_screen.my_side][slot] == null
		_screen.view_at(_screen.my_side, slot).selected = empty and landing in [-1, slot]


func _light(state: MatchState, selection: CardMatchSelection, my_side: int, foe: int) -> void:
	if selection.is_ally_stage():
		ally.light()
		return
	if selection.is_flip_right():
		# 反転権は敵味方どちらの砂時計も対象に取れる(GameDesign.md 2章)。
		for side in [my_side, foe]:
			for slot in MatchState.BOARD_SIZE:
				_screen.view_at(side, slot).selected = state.board[side][slot] != null
		return
	if selection.is_targeting():
		# 砂術は置く枠を持たないため slot が -1 のまま。対象がどちら側かはカードが決める
		# (GameDesign.md 6章)。砂時計の設置効果(ハロー/ピボット等の味方対象を含む)も
		# 同じくカードが決めた側を光らせる。
		var card: CardData = MatchDeckTop.card_at(state, my_side, selection.hand_index)
		var side: int = (
			_screen._spell.target_side(card)
			if selection.slot < 0
			else _screen._effect_target.target_side(card)
		)
		for slot in MatchState.BOARD_SIZE:
			_screen.view_at(side, slot).selected = CardMatchEffectTarget.can_target(
				state, card, side, slot
			)
		_screen.foe_bar.targetable = CardMatchEffectTarget.can_target_face(card)
		return
	if selection.is_hand_selection():
		# 砂術は枠へ置かない。
		var picked := MatchDeckTop.card_at(state, my_side, selection.hand_index)
		if picked != null and not picked.is_spell:
			relight()
		return
	if not selection.is_board_selection():
		return
	_screen.view_at(my_side, selection.slot).selected = true
	var attacker: CardInstance = state.board[my_side][selection.slot]
	if attacker == null or not attacker.can_attack():
		return
	for slot in state.attackable_slots(foe):
		var view: CardView = _screen.view_at(foe, slot)
		view.selected = true
		var preview: Dictionary = MatchCombatPreview.compute(state, my_side, selection.slot, slot)
		view.preview_health = preview["target_health"]
		view.preview_dead = preview["target_dead"]
	_screen.foe_bar.targetable = state.can_attack_player(my_side, attacker)
	refresh_own_preview()


## 攻撃側の「この攻撃の後どうなるか」だけを組み直す。指している相手が変わったときに
## 盤面全体を同期し直さずに済むよう、相手側の予測とは分けてある。
##
## 相打ちである以上、攻撃側の結果まで見せないと判断できない。**狙う相手の上に
## カーソルがある間はその1組の結果**を出し、離れているときは狙える相手が複数いて
## 1つに定まらないため**最も自分が削られる組**(最悪の場合)を出す(GameDesign.md 9章)。
## 安全に見えて実は死ぬ、という取り違えを避けるため。
func refresh_own_preview() -> void:
	var state: MatchState = _screen.state
	var selection: CardMatchSelection = _screen.selection
	var my_side: int = _screen.my_side
	var own: CardView = _screen.view_at(my_side, selection.slot)
	own.preview_health = -1
	own.preview_dead = false
	own.queue_redraw()
	if not selection.is_board_selection():
		return
	var attacker: CardInstance = state.board[my_side][selection.slot]
	if attacker == null or not attacker.can_attack():
		return
	var candidates: Array = state.attackable_slots(MatchState.other_side(my_side))
	if state.can_attack_player(my_side, attacker):
		candidates.append(CardMatchSelection.FACE)
	if selection.hover_target in candidates:
		candidates = [selection.hover_target]
	for slot in candidates:
		var preview: Dictionary = MatchCombatPreview.compute(state, my_side, selection.slot, slot)
		var worse: bool = own.preview_health < 0 or preview["attacker_health"] < own.preview_health
		if worse:
			own.preview_health = preview["attacker_health"]
			own.preview_dead = preview["attacker_dead"]


## 「反転」ボタンにカーソルが乗った。選んでいる駒の反転後と、この手番の終わりの値を出す
## (GameDesign.md 9章)。
func show_flip_forecast() -> void:
	var selection: CardMatchSelection = _screen.selection
	if not _screen._my_turn() or not selection.is_board_selection():
		return
	var view: CardView = _screen.view_at(_screen.my_side, selection.slot)
	view.flip_preview = TurnForecast.flip(_screen.state, _screen.my_side, selection.slot)
	view.queue_redraw()


## 「ターン終了」にカーソルが乗った。砂が落ちて割れる自分の駒へひびと「破壊」を出す。
func show_turn_end_forecast() -> void:
	if not _screen._my_turn():
		return
	for slot in TurnForecast.doomed_slots(_screen.state, _screen.my_side):
		var view: CardView = _screen.view_at(_screen.my_side, slot)
		view.crack_preview = true
		view.preview_health = 0
		view.preview_dead = true
		view.queue_redraw()


## 反転・ターン終了のボタンから離れた。ひびの「破壊」が攻撃側の予測を上書きしているため、
## それを組み直す。ターン終了の前の対象選択の間は、ひびを出したままにする。
func clear_forecast() -> void:
	for view in _screen._own_slots:
		if view.crack_preview:
			view.preview_health = -1
			view.preview_dead = false
		view.flip_preview = {}
		view.crack_preview = false
		view.queue_redraw()
	if _screen.selection.is_board_selection():
		refresh_own_preview()
	elif _screen.selection.is_turn_end():
		show_turn_end_forecast()


## 身構え(GameDesign.md 9章「対局画面の手触り」)。狙える(=光っている)相手へ
## カーソルが乗ったら `CardView.brace` を立てる。
func on_hovered(view: CardView) -> void:
	if view.selected:
		view.brace = true


## 離れた、あるいは何らかの理由で光りが消える直前。どの駒が離れたかは問わず、
## 身構えている駒があれば戻す(最大でも1体しか身構えていないため)。
func on_left() -> void:
	_clear_brace()


func _clear_brace() -> void:
	for view in _screen._foe_slots:
		view.brace = false
	for view in _screen._own_slots:
		view.brace = false


## 1手が決まった。選ぶための印(選択の輪・予測の札・「反転」の板)を、演出の前に下げる。
## 動いている駒の足元に、選んでいたときの印が残らないようにするため。
func hush() -> void:
	clear_forecast()
	_screen._forecast.clear()
	_clear_brace()
	_screen.foe_bar.targetable = false
	for view: CardView in _screen._own_slots + _screen._foe_slots:
		view.selected = false
		view.preview_health = -1
		view.preview_dead = false
	_screen._flip_fold.set_shown(false)
