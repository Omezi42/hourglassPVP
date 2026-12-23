class_name CardMatchReader
extends RefCounted
## 読む札(GameDesign.md 9章「札で読む」)。場の駒の脇、直前の手・ログのカード名の近くに、手札と同じ札が立つ。
## 場の駒は攻撃力と体力をいまの値で出し、下の端に「いまの状態」を1行添える(何をすべきかは書かない)。
## 札は入力を受けない。離れれば消え、中を押しに行く先が無いため。

const UNIT := 1.92
const UNIT_PORTRAIT := 2.6
const START_UNIT := 0.7
const RISE_SECONDS := 0.15
const FADE_IN := 2.0
const OPEN_LEAD := 1.2
const MARGIN := 8.0
## 駒の器から離す量と、出始めの高さ(触れる範囲の上端からの割合)。
const PIECE_GAP := 6.0
const POINTER_GAP := Vector2(22.0, 18.0)
const START_HEIGHT := 0.45
## 名前から外れてから消すまで。隣の名前へ移る途中で点滅させないため。
const HIDE_DELAY := 0.15

const FROM_FOE := "相手の砂時計(奪った)"
const FROM_ME := "自分の砂時計(奪われた)"
const CHAINED := "次のターンは攻撃できない"
const CAGED := "檻に封じられている(攻撃できない)"
const FLIP_SEALED := "反転できない(封じられた)"
const FRESH := "次の自分のターンから動ける"
const SPENT := "このターンの%sは済み"
const JOIN := "・"

var _screen: Control
var _layer := Control.new()
var _card: HandCard
var _from := Vector2.ZERO
var _to := Vector2.ZERO
var _risen := 0.0
var _leaving := -1.0
## 盤面の外(ログのモーダル)から出したか。その間は盤面の状態で引っ込めない。
var _off_board := false
## いま読んでいる駒と、出したときの値。
var _unit: CardInstance
var _seen := []


func _init(screen: Control) -> void:
	_screen = screen
	_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	screen.add_child(_layer)


## 場の駒の脇に出してよい状態か。
func allowed() -> bool:
	if _screen.state == null or _screen.state.mulligan_pending or _screen.mulligan_open():
		return false
	if _screen.strike_busy() or _screen.effects.placing():
		return false
	return _screen.selection.is_empty()


func reads_unit() -> bool:
	return _unit != null


func show_unit(side: int, slot: int) -> void:
	var unit: CardInstance = _screen.state.board[side][slot]
	if unit == null or not allowed():
		leave_unit()
		return
	if unit == _unit:
		return
	hide_now()
	_unit = unit
	_seen = _face_of(unit)
	_off_board = false
	_card = HandCard.new(unit.data)
	_card.set_stats(unit.attack, unit.health)
	_card.set_words(CardWords.unit_paragraphs(unit), status_of(unit, side))
	var body: Rect2 = _screen._gesture.body_of(side, slot)
	var from := body.position + Vector2(body.size.x * 0.5, body.size.y * START_HEIGHT)
	var half := _half()
	var toward := 1.0 if from.x < _screen.size.x * 0.5 else -1.0
	var away := body.size.x * 0.5 + half.x + PIECE_GAP
	_stand(from, from + Vector2(away * toward, 0.0))


## 直前の手の列・ログのカード名。指の近くに出す。
func show_card(card: CardData, off_board := false) -> void:
	if card == null or (not off_board and not allowed()):
		hide_now()
		return
	hide_now()
	_off_board = off_board
	_card = HandCard.new(card)
	_card.set_words(CardWords.paragraphs(card))
	var at: Vector2 = _screen._gesture.pointer
	var half := _half()
	var bounds := Rect2(Vector2.ZERO, _screen.size).grow(-MARGIN)
	_stand(at, _beside(at, half * 2.0, bounds) + half)


## 指の右下。画面の外へ出るときは反対側へ回す。
static func _beside(pointer: Vector2, card: Vector2, bounds: Rect2) -> Vector2:
	var at := pointer + POINTER_GAP
	if at.x + card.x > bounds.end.x:
		at.x = pointer.x - POINTER_GAP.x - card.x
	if at.y + card.y > bounds.end.y:
		at.y = pointer.y - POINTER_GAP.y - card.y
	return at.max(bounds.position)


func _stand(from: Vector2, to: Vector2) -> void:
	var half := _half()
	var room: Vector2 = _screen.size
	_from = from
	_to.x = clampf(to.x, half.x + MARGIN, room.x - half.x - MARGIN)
	_to.y = clampf(to.y, half.y + MARGIN, maxf(room.y - half.y - MARGIN, half.y + MARGIN))
	_risen = 0.0
	_leaving = -1.0
	_card.open_unit = _full_unit()
	_layer.add_child(_card)
	# 直前の手の列・ログより手前へ。
	_layer.move_to_front()
	_lay()


func _full_unit() -> float:
	var layout := CardMatchLayout.current()
	var wanted := (UNIT_PORTRAIT if layout.portrait else UNIT) * TextSize.factor()
	return minf(wanted, (layout.screen_size.y - MARGIN * 2.0) / CardFaceInk.SPELL_OPEN_HEIGHT)


func _half() -> Vector2:
	var tall := CardFaceInk.height(_card.card_data(), 1.0)
	return Vector2(CardFaceInk.WIDTH, tall) * _full_unit() * 0.5


func tick(delta: float) -> void:
	if _card == null:
		return
	if _leaving >= 0.0:
		_leaving -= delta
		if _leaving < 0.0:
			hide_now()
			return
	if _risen < 1.0:
		_risen = minf(_risen + delta / RISE_SECONDS, 1.0)
		_lay()


func _lay() -> void:
	var k := 1.0 - pow(1.0 - _risen, 3.0)
	_card.position = _from.lerp(_to, k)
	_card.unit = lerpf(START_UNIT, _full_unit(), k)
	_card.open = minf(k * OPEN_LEAD, 1.0)
	_card.modulate.a = minf(k * FADE_IN, 1.0)
	_card.lay()


## 駒から離れた。
func leave_unit() -> void:
	if _unit != null:
		hide_now()


## 名前から離れた。
func leave() -> void:
	if _card != null and _unit == null and _leaving < 0.0:
		_leaving = HIDE_DELAY


func hide_now() -> void:
	_leaving = -1.0
	_unit = null
	if _card != null:
		_card.queue_free()
		_card = null


## 盤面が変わった。読んでいた駒の値が変わったか、出してよい状態でなくなったら引っ込める。
func sync() -> void:
	if _card == null or _off_board:
		return
	if not allowed() or (_unit != null and _seen != _face_of(_unit)):
		hide_now()


static func _face_of(unit: CardInstance) -> Array:
	return [unit.data, unit.attack, unit.health, unit.silenced, unit.granted_effects.size()]


## いまの状態の1行。自分の駒は、このターンに済んだ動きも書く。
func status_of(unit: CardInstance, side: int) -> String:
	var notes := PackedStringArray()
	if CardTurncoatEffects.is_seized(unit, side):
		notes.append(FROM_FOE if side == _screen.my_side else FROM_ME)
	match CardSealEffects.mark_of(unit):
		CardSealEffects.Mark.CAGE:
			notes.append(CAGED)
		CardSealEffects.Mark.CHAIN:
			notes.append(CHAINED)
	if unit.flip_sealed:
		notes.append(FLIP_SEALED)
	if side != _screen.my_side:
		return JOIN.join(notes)
	if unit.is_fresh():
		notes.append(FRESH)
		return JOIN.join(notes)
	var done := PackedStringArray()
	if unit.attacks_this_turn >= unit.max_attacks() and not unit.data.cannot_attack:
		done.append("攻撃")
	if unit.flipped_this_turn:
		done.append("反転")
	if not done.is_empty():
		notes.append(SPENT % "と".join(done))
	return JOIN.join(notes)
