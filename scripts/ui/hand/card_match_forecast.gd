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


## 対象選択で1体を指した。同士討ちは組が決まるまで結果が決まらないので、2体目が1体しかいないときだけ出す。
func show_aim(selection: CardMatchSelection, card: CardData, target: Dictionary) -> void:
	if target.slot >= 0 and CardMatchEffectTarget.picks_foe_pair(card):
		var others := CardMatchEffectTarget.second_candidates(
			_screen.state, card, _screen.my_side, selection.slot, target.slot
		)
		if others.size() != 1:
			clear()
			return
		target = CardMatchEffectTarget.pair_target(card, target.side, target.slot, others[0])
	_show_held(selection, target)


## 2段の対象選択。味方をまだ指していなければ(`second_slot` が -1)、選んだ相手の側だけを出す。
## 同士討ちは2体目を指すまで何も出さない。
func show_pair(selection: CardMatchSelection, card: CardData, second_slot: int) -> void:
	if second_slot < 0 and CardMatchEffectTarget.picks_foe_pair(card):
		clear()
		return
	var target := CardMatchEffectTarget.pair_target(
		card, selection.foe_side, selection.foe_slot, second_slot
	)
	_show_held(selection, target)
	if second_slot < 0:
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


## 選んでいる札を `target` へ使った後。
func _show_held(selection: CardMatchSelection, target: Dictionary) -> void:
	if selection.slot < 0:
		show_cast(selection.hand_index, target)
	else:
		show_play(selection.hand_index, selection.slot, target)


func _show(changes: Array) -> void:
	clear()
	_changes = changes
	restore()


func _write(change: Dictionary, health: int, dead: bool) -> void:
	var view: CardView = _screen.view_at(change["side"], change["slot"])
	view.preview_health = health
	view.preview_dead = dead
	view.queue_redraw()
