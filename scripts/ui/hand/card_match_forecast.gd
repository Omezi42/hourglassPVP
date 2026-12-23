class_name CardMatchForecast
extends RefCounted
## 手を決める前の「起きた後の体力」(GameDesign.md 9章「操作」)。変わる駒すべてへ、攻撃の予測と同じ丸で出す。
## 出したものは自分で覚えていて、消すのも、盤面を描き直した後に出し直すのもここが持つ。

var _screen: Control
var _changes: Array = []


func _init(screen: Control) -> void:
	_screen = screen


## 手札の砂時計を枠へ出した後。
func show_play(index: int, slot: int, target := {}) -> void:
	_show(SpellForecast.compute_play(_screen.state, _screen.my_side, index, slot, target))


## 手札の砂術を撃った後。
func show_cast(index: int, target := {}) -> void:
	_show(SpellForecast.compute(_screen.state, _screen.my_side, index, target))


## 2段の対象選択。味方をまだ指していなければ(`own_slot` が -1)、選んだ相手の側だけを出す。
func show_pair(selection: CardMatchSelection, own_slot: int) -> void:
	var target := {"side": selection.foe_side, "slot": selection.foe_slot}
	if own_slot >= 0:
		target[CardDuelEffects.OWN_SLOT_KEY] = own_slot
	if selection.slot < 0:
		show_cast(selection.hand_index, target)
	else:
		show_play(selection.hand_index, selection.slot, target)
	if own_slot < 0:
		_show(
			_changes.filter(
				func(change: Dictionary) -> bool: return change["side"] == selection.foe_side
			)
		)


## 反転権を使った後。
func show_flip(side: int, slot: int) -> void:
	var unit: CardInstance = _screen.state.board[side][slot]
	_show([{"side": side, "slot": slot, "health": unit.attack, "dead": unit.attack <= 0}])


func clear() -> void:
	for change: Dictionary in _changes:
		_write(change, -1, false)
	_changes = []


## 盤面を描き直すと丸が消えるため、出していたものを書き直す(`CardMatchTargets.refresh()`)。
func restore() -> void:
	for change: Dictionary in _changes:
		_write(change, change["health"], change["dead"])


func _show(changes: Array) -> void:
	clear()
	_changes = changes
	restore()


func _write(change: Dictionary, health: int, dead: bool) -> void:
	var view: CardView = _screen.view_at(change["side"], change["slot"])
	view.preview_health = health
	view.preview_dead = dead
	view.queue_redraw()
