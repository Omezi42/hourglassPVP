class_name CardMatchLogCell
extends Control
## 対局ログの器1つ(GameDesign.md 9章「結果とログ」)。絵と、乗る・押すの反応だけを持つ。
## 名前は `CardMatchLogBlock` が絵を全部描いたあとへまとめて書く(隣の器の砂が字を隠さないように)。

## カーソルが上にある・離れた・タッチで押して離した。
signal hovered(cell: CardMatchLogCell)
signal left(cell: CardMatchLogCell)
signal tapped(cell: CardMatchLogCell)

## 名前と起きたことの行の高さ(字の大きさに対する比)。
const LEADING := 1.2
## 乗ると浮く量。
const LIFT := 3.0
## 立っている器の影の、置き場所(x は倍率を掛ける前の値)と大きさ(器の高さに対する比)。
const SHADOW_AT := Vector2(7.0, -1.0)
const SHADOW_SIZE := Vector2(0.36, 0.07)
const SHADOW_ALPHA := 0.30
## 倒れた器の、高さ・足元のずれ・影(器の高さに対する比)と傾き。
const FALLEN_TALL := 0.94
const FALLEN_AT := Vector2(-0.28, 0.02)
const FALLEN_TURN := 50.0
const FALLEN_SHADOW := Vector2(0.46, 0.09)
const FALLEN_DARKEN := 0.2
## 反転したあとの攻撃力と体力の丸。
const STAT_RADIUS := 11.5
const STAT_AT := 0.42
const STAT_LIFT := 0.9

var cell: CardMatchLogMoves.Cell
var _look: CardMatchLogLook
var _body: PaintedShape
var _rest := Vector2.ZERO
var _press := PressTracker.new()
var _tween: Tween


## `block_height` は載っている地層の高さ(倒れた器へかぶせる砂の模様を、地層の絵と続けるため)。
func _init(
	what: CardMatchLogMoves.Cell,
	look: CardMatchLogLook,
	at: Rect2,
	strata: SandStrata,
	block_height: float,
	warm: bool,
	flipped: bool
) -> void:
	cell = what
	_look = look
	position = at.position
	size = at.size
	_rest = Vector2(at.size.x * 0.5, look.vessel)
	_body = PaintedShape.new(_paint_body)
	_body.position = _rest
	add_child(_body)
	if cell.broken:
		_rest += FALLEN_AT * look.vessel
		_body.position = _rest
		_body.rotation = deg_to_rad(FALLEN_TURN)
		_body.self_modulate = Color.WHITE.darkened(FALLEN_DARKEN)
		var foot := Vector2(at.size.x * 0.5, look.vessel)
		var sand := PaintedShape.new(
			func(shape: PaintedShape) -> void:
				strata.mound(shape, at.position + foot, look.vessel, block_height, warm, flipped)
		)
		sand.position = foot
		add_child(sand)
	mouse_entered.connect(_on_entered)
	mouse_exited.connect(_on_exited)


func _draw() -> void:
	var foot := Vector2(size.x * 0.5, _look.vessel)
	var ratio := FALLEN_SHADOW if cell.broken else SHADOW_SIZE
	var shade := UiKit.ellipse(foot + SHADOW_AT * _look.grow, ratio * _look.vessel)
	UiKit.fill(get_canvas_item(), shade, Color(SandPalette.today().ink, SHADOW_ALPHA))


func _paint_body(shape: PaintedShape) -> void:
	if cell.broken:
		SandMarks.likeness(shape, Vector2.ZERO, _look.vessel * FALLEN_TALL, cell.card)
		return
	SandMarks.likeness(shape, Vector2.ZERO, _look.vessel, cell.card)
	if not cell.flipped:
		return
	var font := TextGlyphs.ui_font()
	var plate := SandPalette.today().plate_low
	var radius := STAT_RADIUS * _look.grow
	var at := Vector2(_look.vessel * STAT_AT, -radius * STAT_LIFT)
	SandMarks.number(shape, font, at, radius, cell.health, SandPalette.health, plate)
	at.x = -at.x
	SandMarks.number(shape, font, at, radius, cell.attack, SandPalette.attack, plate)


func _gui_input(event: InputEvent) -> void:
	if not TouchInput.active:
		# `mouse_entered` は指の位置(`CardMatchGesture.pointer`)の更新より先に届くので、札は動いたときに出す。
		if event is InputEventMouseMotion:
			hovered.emit(self)
		return
	match _press.feed(event, size):
		PressTracker.Result.PRESSED:
			_rise(1.0)
		PressTracker.Result.CONFIRMED:
			_rise(0.0)
			tapped.emit(self)
		PressTracker.Result.CANCELED:
			_rise(0.0)


## 押したまま一覧を送り始めた(`TouchScroll`)。
func _notification(what: int) -> void:
	if what == NOTIFICATION_SCROLL_BEGIN and _press.cancel():
		_rise(0.0)


func _on_entered() -> void:
	if not TouchInput.active:
		_rise(1.0)


func _on_exited() -> void:
	_rise(0.0)
	if not TouchInput.active:
		left.emit(self)


func _rise(amount: float) -> void:
	if not is_inside_tree():
		return
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_tween = create_tween().set_parallel().set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	var to := _rest - Vector2(0.0, LIFT * _look.grow * amount)
	_tween.tween_property(_body, "position", to, UiPalette.DUR_HOVER)
	var glow := Color.WHITE.lerp(ClickArea.HOVER_MODULATE, amount)
	_tween.tween_property(_body, "modulate", glow, UiPalette.DUR_HOVER)
