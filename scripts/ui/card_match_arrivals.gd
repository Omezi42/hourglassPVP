class_name CardMatchArrivals
extends RefCounted
## 効果の結果を、演出がその枠へ届いた瞬間に見せる(GameDesign.md 9章)。
##
## 状態は手を打った瞬間に最後まで解決するため、演出の途中で盤面を描き直すと(攻撃の終わり・
## 手番の切り替わり・駒の選択)、まだ届いていない効果の結果まで見えてしまう。演出を組んだ時点で
## 狙う枠を控え、届くまでその枠を前の見た目のまま置く(`CardMatchScreen._refresh_row()` が見る)。

## 紋章(カードの演出を持たない効果)の番号。
const EMBLEM := 0

var _screen: Control
## まだ届いていない枠。`brings` は、組んだ時点で枠が空いていた(その効果が駒を出す)か。
## {"side":..., "slot":..., "gen":..., "brings": bool}
var _waits: Array[Dictionary] = []


func _init(screen: Control) -> void:
	_screen = screen


func clear() -> void:
	_waits.clear()


## 効果が状態を変える直前に呼ぶ。プレイヤーを狙うもの(`slot` が -1)は枠を持たない。
func hold(entries: Array, gen: int) -> void:
	for entry: Dictionary in entries:
		var side: int = entry["side"]
		var slot: int = entry["slot"]
		if slot < 0 or _find(side, slot, gen) >= 0:
			continue
		var empty: bool = _screen.state.board[side][slot] == null
		_waits.append({"side": side, "slot": slot, "gen": gen, "brings": empty})


## 枠 (`side`, `slot`) を、まだ描き直してはいけないか。奪った駒は、元の枠が待っているあいだ
## 移った先へも出さない。
func keeps(side: int, slot: int) -> bool:
	var unit: CardInstance = _screen.state.board[side][slot]
	for wait in _waits:
		if wait["side"] == side and wait["slot"] == slot:
			return true
		if unit != null and _screen.view_at(wait["side"], wait["slot"]).unit == unit:
			return true
	return false


## 番号 `gen` の演出が枠へ届いた。出す駒はここで砂から立ち、居る駒は印と一言を合わせる。
## 同じ枠を次の演出も狙っていれば、印と一言はそちらが届くまで待つ。`rate` は演出の尺の割合。
func land(side: int, slot: int, gen: int, rate: float) -> void:
	var at := _find(side, slot, gen)
	if at < 0:
		return
	var wait: Dictionary = _waits.pop_at(at)
	var unit: CardInstance = _screen.state.board[side][slot]
	if unit == null:
		return
	var view: CardView = _screen.view_at(side, slot)
	if unit == view.unit:
		if not keeps(side, slot):
			_show(view, side, unit)
	elif wait["brings"]:
		_show(view, side, unit)
		view.motion.play_land(CardUnitFx.weight_for_cost(unit.data.cost), rate)
	elif not keeps(side, slot) and not _stands_elsewhere(unit):
		# 別の駒に置き換わった(砂人形)。枠を移った駒(寝返り・交換)は、演出の終わりでまとめて合わせる。
		_show(view, side, unit)


## 番号 `gen` の演出が待たせている枠すべてへ届いた。
func land_all(gen: int, rate: float) -> void:
	for wait in _waits.duplicate():
		if wait["gen"] == gen:
			land(wait["side"], wait["slot"], gen, rate)


func _show(view: CardView, side: int, unit: CardInstance) -> void:
	view.show_unit(unit)
	_screen._mark_unit(view, side, unit)


func _stands_elsewhere(unit: CardInstance) -> bool:
	for side: int in _screen.state.board:
		for slot in MatchState.BOARD_SIZE:
			if _screen.view_at(side, slot).unit == unit:
				return true
	return false


func _find(side: int, slot: int, gen: int) -> int:
	for i in _waits.size():
		var wait := _waits[i]
		if wait["side"] == side and wait["slot"] == slot and wait["gen"] == gen:
			return i
	return -1
