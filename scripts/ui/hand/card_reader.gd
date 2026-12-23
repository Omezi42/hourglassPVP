class_name CardReader
extends Control
## 対局の外で読む札(GameDesign.md 9章「札で読む」)。触れている物の脇に、手札と同じ札が立つ。
## 札は入力を受けない。離れれば消え、中を押しに行く先が無いため。対局中は `CardMatchReader` が受け持つ。

const UNIT := 1.92
const UNIT_PORTRAIT := 2.6
const START_UNIT := 0.7
const RISE_SECONDS := 0.15
## 隣の器へ移る途中で点滅させないため、離れてから消すまで置く間。
const LEAVE_SECONDS := 0.15
const FADE_IN := 2.0
const OPEN_LEAD := 1.2
const MARGIN := 8.0
const GAP := 8.0

var _shown: CardData
var _card: HandCard
var _from := Vector2.ZERO
var _to := Vector2.ZERO
var _tween: Tween
var _leaving: Tween


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _ready() -> void:
	visibility_changed.connect(
		func() -> void:
			if not is_visible_in_tree():
				hide_now()
	)


## `body`(画面の上の矩形)の脇に `card` を出す。画面の中央に近い側へ立てる。
func show_card(card: CardData, body: Rect2) -> void:
	_stop(_leaving)
	if card == _shown and _card != null:
		return
	hide_now()
	_shown = card
	_card = HandCard.new(card)
	_card.set_words(CardWords.paragraphs(card))
	_card.open_unit = _full_unit()
	add_child(_card)
	var room := Vector2(ScreenOrientation.base_size())
	var half := Vector2(CardFaceInk.WIDTH, CardFaceInk.height(card, 1.0)) * _card.open_unit * 0.5
	_from = body.get_center()
	var toward := 1.0 if _from.x < room.x * 0.5 else -1.0
	_to = _from + Vector2((body.size.x * 0.5 + half.x + GAP) * toward, 0.0)
	if ScreenOrientation.is_portrait():
		# 縦は脇に置くと指の幅に隠れるため、器の上へ出す。
		_to = Vector2(_from.x, body.position.y - GAP - half.y)
	_to = _to.clamp(half + Vector2.ONE * MARGIN, (room - half - Vector2.ONE * MARGIN).max(half))
	_grow(0.0)
	_tween = create_tween()
	_tween.tween_method(_grow, 0.0, 1.0, RISE_SECONDS)


## 離れた。
func leave() -> void:
	_stop(_leaving)
	if _card == null:
		return
	_leaving = create_tween()
	_leaving.tween_interval(LEAVE_SECONDS)
	_leaving.tween_callback(hide_now)


func hide_now() -> void:
	_stop(_tween)
	_stop(_leaving)
	_shown = null
	if _card != null:
		_card.queue_free()
		_card = null


func _full_unit() -> float:
	var portrait := ScreenOrientation.is_portrait()
	var wanted := (UNIT_PORTRAIT if portrait else UNIT) * TextSize.factor()
	var room := float(ScreenOrientation.base_size().y) - MARGIN * 2.0
	return minf(wanted, room / CardFaceInk.SPELL_OPEN_HEIGHT)


func _grow(risen: float) -> void:
	var k := 1.0 - pow(1.0 - risen, 3.0)
	_card.position = _from.lerp(_to, k)
	_card.unit = lerpf(START_UNIT, _full_unit(), k)
	_card.open = minf(k * OPEN_LEAD, 1.0)
	_card.modulate.a = minf(k * FADE_IN, 1.0)
	_card.lay()


static func _stop(tween: Tween) -> void:
	if tween != null and tween.is_valid():
		tween.kill()
