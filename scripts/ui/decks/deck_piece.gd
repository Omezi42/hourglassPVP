class_name DeckPiece
extends SandTap
## 編成中のデッキに入れたカード1種(GameDesign.md 9章「デッキ編集」)。砂の上に立つ小さな器と、
## コスト・攻撃力・体力・名前・枚数。同名の2枚は1つにまとめて「×2」を添える。
## 触れる(タッチは押さえる)と読め、押すと1枚が一覧へ戻る。

signal picked(piece: DeckPiece)
signal aimed(piece: DeckPiece)
signal left

const HOLD_SECONDS := 0.28
const RISE := 0.05
const SINK := 0.05
const SHADOW_AT := Vector2(0.06, 0.0)
const SHADOW := Vector2(0.42, 0.06)
const SHADOW_ALPHA := 0.4
const COST_AT := Vector2(-0.33, -0.90)
const STAT_AT := Vector2(0.32, -0.15)
const MARK_RADIUS := 0.125
const MARK_MIN := 9.0
const PAIR := "×%d"
const PAIR_AT := Vector2(0.38, -0.90)
const PUNCH := 0.45
const PUNCH_SECONDS := 0.26
const RISE_SECONDS := 0.18

var card: CardData
var count := 1
## 並びの中の自分の場所。
var goal := Vector2.ZERO
var _tall := 80.0
var _name_px := 15
var _name_drop := 20.0
## 砂の上へ出ている割合。
var _rise := 1.0
var _body := PaintedShape.new(_paint_body)
var _pair := PaintedShape.new(_paint_pair)
var _held := false
var _hold: Tween
var _glide: Tween
var _growth: Tween
var _punch: Tween


func _init(p_card: CardData) -> void:
	super()
	card = p_card
	# 運んできた札を、器の上でも置けるようにする。
	mouse_filter = Control.MOUSE_FILTER_PASS
	add_child(_body)
	add_child(_pair)
	felt.connect(_lay)
	mouse_entered.connect(_on_entered)
	mouse_exited.connect(left.emit)
	button_down.connect(_on_down)
	button_up.connect(_on_up)
	pressed.connect(_on_pressed)


## 枠の大きさ・器の高さ・名前の字。
func fit(p_size: Vector2, tall: float, name_px: int, name_drop: float) -> void:
	size = p_size
	_tall = tall
	_name_px = name_px
	_name_drop = name_drop
	_body.repaint()
	_pair.repaint()
	queue_redraw()
	_lay()


func set_count(value: int) -> void:
	if value == count:
		return
	count = value
	queue_redraw()
	_pair.repaint()
	_stop(_punch)
	_punch = create_tween()
	_punch.tween_method(_set_punch, 1.0, 0.0, PUNCH_SECONDS)


## 器の足元(枠の中)。
func foot() -> Vector2:
	return Vector2(size.x * 0.5, size.y - _name_drop - _name_px * 0.5)


func tall() -> float:
	return _tall


## 器の見えている範囲(画面の上)。
func body_rect() -> Rect2:
	var wide := _tall * HourglassForms.BOX.x / HourglassForms.BOX.y
	return Rect2(global_position + foot() - Vector2(wide * 0.5, _tall), Vector2(wide, _tall))


func rise(amount: float) -> void:
	_stop(_growth)
	_rise = amount
	_lay()


## 砂から立ち上がる。
func stand_up() -> void:
	_stop(_growth)
	_growth = create_tween().set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	_growth.tween_method(_set_rise, _rise, 1.0, RISE_SECONDS)


func _set_rise(value: float) -> void:
	_rise = value
	_lay()


func settle(at: Vector2) -> void:
	_stop(_glide)
	position = at


func glide(to: Vector2, seconds: float) -> void:
	_stop(_glide)
	_glide = create_tween()
	_glide.set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	_glide.tween_property(self, "position", to, seconds)


func _lay() -> void:
	var lift := _press * SINK - _hover * (1.0 - _press) * RISE
	_body.position = foot() + Vector2(0.0, lift * _tall)
	_body.scale = Vector2.ONE * maxf(_rise, 0.0)
	_body.modulate.a = clampf(_rise, 0.0, 1.0)
	_pair.position = _body.position + PAIR_AT * _tall
	_pair.modulate.a = _body.modulate.a


func _set_punch(value: float) -> void:
	_pair.scale = Vector2.ONE * (1.0 + PUNCH * value)


# --- 指 -----------------------------------------------------------------


func _on_entered() -> void:
	if not TouchInput.active:
		aimed.emit(self)


func _on_down() -> void:
	_held = false
	if not TouchInput.active:
		return
	_stop(_hold)
	_hold = create_tween()
	_hold.tween_interval(HOLD_SECONDS)
	_hold.tween_callback(_on_held)


func _on_held() -> void:
	_held = true
	aimed.emit(self)


func _on_up() -> void:
	_stop(_hold)
	if _held:
		left.emit()


func _on_pressed() -> void:
	if not _held:
		picked.emit(self)
	_held = false


static func _stop(tween: Tween) -> void:
	if tween != null and tween.is_valid():
		tween.kill()


func _notification(what: int) -> void:
	if what == NOTIFICATION_SCROLL_BEGIN:
		_stop(_hold)


# --- 描画 ---------------------------------------------------------------


func _draw() -> void:
	var palette := SandPalette.today()
	var shade := Color(palette.plate_low, SHADOW_ALPHA)
	UiKit.glow(get_canvas_item(), foot() + SHADOW_AT * _tall, SHADOW * _tall, shade)
	var at := Vector2(size.x * 0.5, size.y - _name_px * 0.5)
	var middle := HORIZONTAL_ALIGNMENT_CENTER
	SandText.line(self, card.display_name, at, _name_px, palette.ink, middle, size.x)


func _paint_pair(shape: PaintedShape) -> void:
	if count > 1:
		SandMarks.tag(shape, Vector2.ZERO, PAIR % count, _name_px)


func _paint_body(shape: PaintedShape) -> void:
	SandMarks.likeness(shape, Vector2.ZERO, _tall, card)
	var font := TextGlyphs.ui_font()
	var plate := SandPalette.today().plate_low
	var radius := maxf(_tall * MARK_RADIUS, MARK_MIN)
	var cost_at := COST_AT * _tall
	SandMarks.number(shape, font, cost_at, radius, card.cost, SandPalette.cost, plate, true)
	if card.is_spell:
		return
	var at := STAT_AT * _tall
	var health := card.initial_health()
	SandMarks.number(shape, font, at, radius, health, SandPalette.health, plate)
	at.x = -at.x
	SandMarks.number(shape, font, at, radius, card.initial_attack, SandPalette.attack, plate)
