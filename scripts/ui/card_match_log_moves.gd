class_name CardMatchLogMoves
extends RefCounted
## 対局ログの記録を「1ターン → 1手 → 器」へ組み直す(GameDesign.md 9章「結果とログ」)。描画は持たない。
## `CardMatchLog` が控えた値だけを使い、文からは読み取らない。

enum Kind { VESSEL, PLAYER, FLIP_RIGHT, WORDS }

const PLAYED := "出した"
const CAST := "使った"
const FLIPPED := "反転"
const BROKEN := "砕けた"
const REVEALED := "山札の上を公開"
## 返ったその手のうちに砕けた器。
const FLIPPED_BROKEN := "反転して砕けた"


## 1手の中に並ぶ1つ。
class Cell:
	extends RefCounted
	var kind := Kind.VESSEL
	var side := -1
	var card: CardData
	## 器の名前の下に書く、起きたこと。
	var note := ""
	var broken := false
	## 反転したあとの攻撃力と体力。
	var flipped := false
	var attack := 0
	var health := 0
	## HPの増減(減ったら負)。
	var amount := 0
	## 決着・時間切れの字と、その下の1行。
	var heading := ""
	var reason := ""

	func _init(what: Kind, whose: int) -> void:
		kind = what
		side = whose


## 1手。`near` は手番の側、`far` は反対側に起きたこと(矢印の先)。
class Move:
	extends RefCounted
	var near: Array[Cell] = []
	var far: Array[Cell] = []
	var attack := false
	## ターンの終わりに砂が落ちて起きたこと(手ではない)。
	var ending := false


class Turn:
	extends RefCounted
	## 0なら最初の手番より前。
	var number := 0
	var side := -1
	var moves: Array[Move] = []
	## HPが動いた側 → Vector2i(動く前, 動いた後)。
	var hp := {}

	func _init(count: int, whose: int) -> void:
		number = count
		side = whose

	func put(move: Move, cell: Cell) -> void:
		(move.near if cell.side == side else move.far).append(cell)

	func act(cells: Array[Cell]) -> Move:
		var move := Move.new()
		for cell in cells:
			put(move, cell)
		moves.append(move)
		return move

	## 起きたことを付け足す先。ターンの終わりのぶんは、最後の1手と分ける。
	func latest(ending: bool) -> Move:
		if not moves.is_empty() and (moves[-1].ending or not ending):
			return moves[-1]
		var move := act([])
		move.ending = ending
		return move


static func turns(entries: Array[Dictionary]) -> Array[Turn]:
	var out: Array[Turn] = []
	for entry in entries:
		if out.is_empty() or out[-1].number != entry["turn"]:
			out.append(Turn.new(entry["turn"], entry["owner"]))
		_add(out[-1], entry)
	return out


static func _add(turn: Turn, entry: Dictionary) -> void:
	var side: int = entry["side"]
	var cards: Array = entry["cards"]
	match entry["kind"]:
		"play":
			turn.act([_vessel(cards[0], side, PLAYED)])
		"cast":
			turn.act([_vessel(cards[0], side, CAST)])
		"attack":
			var foe := MatchState.other_side(side)
			var struck := Cell.new(Kind.PLAYER, foe)
			if cards.size() > 1:
				struck = _vessel(cards[1], foe, "")
			turn.act([_vessel(cards[0], side, ""), struck]).attack = true
		"flip":
			turn.act([_flipped(entry)])
		"flip_right":
			turn.act([Cell.new(Kind.FLIP_RIGHT, turn.side), _flipped(entry)])
		"note":
			turn.put(turn.latest(entry["ending"]), _vessel(cards[0], side, REVEALED))
		"death":
			_break(turn, turn.latest(entry["ending"]), cards[0], side)
		"damage", "heal":
			_change_hp(turn, entry)
		"time_up", "end":
			var words := Cell.new(Kind.WORDS, turn.side)
			words.heading = entry["heading"]
			words.reason = entry["reason"]
			turn.act([words])


static func _vessel(card: CardData, side: int, note: String) -> Cell:
	var cell := Cell.new(Kind.VESSEL, side)
	cell.card = card
	cell.note = note
	return cell


static func _flipped(entry: Dictionary) -> Cell:
	var cell := _vessel(entry["cards"][0], entry["side"], FLIPPED)
	cell.flipped = true
	cell.attack = entry["attack"]
	cell.health = entry["health"]
	return cell


## その手に出ている器なら倒し、いなければ砕けた器を足す。
static func _break(turn: Turn, move: Move, card: CardData, side: int) -> void:
	var broken: Cell = null
	for cell: Cell in move.near + move.far:
		if cell.card == card and cell.side == side and not cell.broken and broken == null:
			broken = cell
	if broken == null:
		broken = _vessel(card, side, "")
		turn.put(move, broken)
	broken.note = FLIPPED_BROKEN if broken.flipped else BROKEN
	broken.broken = true


## 同じ手の中の同じ向きの増減は1つの丸に足す。
static func _change_hp(turn: Turn, entry: Dictionary) -> void:
	var side: int = entry["side"]
	var change: int = entry["amount"] * (-1 if entry["kind"] == "damage" else 1)
	var left: int = entry["left"]
	var before: int = left - change
	if turn.hp.has(side):
		before = turn.hp[side].x
	turn.hp[side] = Vector2i(before, left)
	var move := turn.latest(entry["ending"])
	for cell: Cell in move.near + move.far:
		if cell.kind == Kind.PLAYER and cell.side == side and cell.amount * change >= 0:
			cell.amount += change
			return
	var hurt := Cell.new(Kind.PLAYER, side)
	hurt.amount = change
	turn.put(move, hurt)
