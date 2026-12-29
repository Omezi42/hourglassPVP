class_name CardSpellReveal
extends Control
## 相手が撃った砂術を、盤面の中央へ札のまま大きく出して読ませる(GameDesign.md 9章「紋章の出どころ」)。
## 模様が動くだけでは、相手が何を撃ったのか読めないため。リプレイ・観戦では両者の砂術に出す。
## 札が砂にほどけた所から模様が動き出す(`CardMatchEffectStrike` が `finished` を待つ)。

signal finished
## 札が現れた・砂へほどけた。
signal opened
signal unraveled

const REVEAL_SCALE := 1.8
const POP_DURATION := 0.16
## 札を読ませる間(GameDesign.md 9章「約0.8秒」)。
const HOLD_DURATION := 0.8
const VANISH_DURATION := 0.24
## 現れる瞬間の縮尺(最終の大きさに対する比)。
const POP_FROM := 0.6
## ほどけるときに膨らむ大きさと、舞う粒。
const VANISH_SWELL := 1.09
const VANISH_GRAINS := 90

## 砂粒と跡の道具(`CardMatchArrange` が渡す)。
var stage: SandStage

var _card_view: CardView
var _tween: Tween
var _busy := false


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_card_view = CardView.new()
	_card_view.mode = CardView.Mode.HAND
	_card_view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_card_view.size = CardView.HAND_SIZE_PX
	_card_view.pivot_offset = CardView.HAND_SIZE_PX * 0.5
	_card_view.visible = false
	add_child(_card_view)


func busy() -> bool:
	return _busy


## `center` は札の中心(親のlocal座標)。`scale_factor` は縦画面の手札の倍率。
func play(card: CardData, center: Vector2, scale_factor: float) -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_busy = true
	opened.emit()
	_card_view.card = card
	_card_view.position = center - CardView.HAND_SIZE_PX * 0.5
	_card_view.visible = true
	_card_view.modulate = Color(1, 1, 1, 0)
	var full := Vector2.ONE * REVEAL_SCALE * scale_factor
	_card_view.scale = full * POP_FROM
	_card_view.queue_redraw()
	_tween = create_tween()
	_tween.set_parallel()
	_tween.tween_property(_card_view, "modulate:a", 1.0, POP_DURATION)
	(
		_tween
		. tween_property(_card_view, "scale", full, POP_DURATION)
		. set_trans(Tween.TRANS_BACK)
		. set_ease(Tween.EASE_OUT)
	)
	_tween.chain().tween_interval(HOLD_DURATION)
	_tween.chain().tween_callback(_unravel.bind(card, center, full.x))
	_tween.chain().tween_property(_card_view, "scale", full * VANISH_SWELL, VANISH_DURATION)
	_tween.parallel().tween_property(_card_view, "modulate:a", 0.0, VANISH_DURATION)
	_tween.chain().tween_callback(_card_view.hide)


## 札が砂にほどけ始める。模様の動きはここから始まる(札が消えきるのを待たない)。
func _unravel(card: CardData, center: Vector2, zoom: float) -> void:
	unraveled.emit()
	var area := CardView.HAND_SIZE_PX * 0.45 * zoom
	var how := SandGrains.spray(VANISH_GRAINS, CardUnitFx.sand_colors(card), area, Vector2(0, -40))
	how.spread = Vector2(220, 140)
	how.life = 0.5
	how.gravity = 260.0
	stage.grains.burst(center, how)
	_busy = false
	finished.emit()


## 対局をまたいで残さない・早送りで飛ばす。
func stop() -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_card_view.visible = false
	if _busy:
		_busy = false
		finished.emit()
