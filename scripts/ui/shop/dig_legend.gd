class_name DigLegend
extends Control
## レジェンドを掘り出す見せ場(GameDesign.md 21章「開封」)。時が止まり、山の砂が空へ昇って砂時計の形に集まり、
## 日が橙金に変わる。砂が一度に落ちて、カードが日の前に大きく立つ。押すと列へ戻る。

signal dismissed

const TITLE := "レジェンド"
const SHAPE_CARD := "sand"
const DARK := Color(0.42, 0.38, 0.50)
const DARK_SECONDS := 0.22
const STOP_SECONDS := 0.35
const GATHER_SECONDS := 0.85
const HOLD_SECONDS := 0.22
const FALL_SECONDS := 0.45
const RETURN_SECONDS := 0.34
const FIGURE := 1.35
const REACH := 46.0
const DROP := 420.0
## 列の札に対する、大きく立つ札の大きさ。
const BIG := 1.62
const POP := 0.9
const TITLE_PX := 46
const PORTRAIT_TITLE_PX := 62
## 大きい札の中心と、見出しの字の下端。
const CARD_AT := Vector2(640.0, 344.0)
const TITLE_AT := Vector2(640.0, 66.0)
const PORTRAIT_CARD_AT := Vector2(360.0, 452.0)
const PORTRAIT_TITLE_AT := Vector2(360.0, 150.0)
const HOVERING := 60
const BURST := 180
const SUN_GLOW := 1.75
const SUN_GLOW_ALPHA := 0.55

## 日の色を替える層(空と砂のあいだ)。
var sky: Control
## 地形の明るさを替える: `func(tint: Color)`。
var light := Callable()
var _card := CardTile.new()
var _title := PaintedShape.new(_paint_title)
var _sun := PaintedShape.new(_paint_sun)
var _portrait := false


func _init() -> void:
	anchor_right = 1.0
	anchor_bottom = 1.0
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	gui_input.connect(_on_input)
	for part: CanvasItem in [_title, _card]:
		part.visible = false
		add_child(part)


## 大きく立っているあいだは、どこを押しても列へ戻る。
func _on_input(event: InputEvent) -> void:
	var button := event as InputEventMouseButton
	if button != null and button.pressed and button.button_index == MOUSE_BUTTON_LEFT:
		dismiss()


func dismiss() -> void:
	if mouse_filter == Control.MOUSE_FILTER_STOP:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		dismissed.emit()


func show_off(pile: DigPile, piles: Array[DigPile], grains: SandGrains, portrait: bool) -> void:
	_portrait = portrait
	if _sun.get_parent() == null:
		sky.add_child(_sun)
	var disc := SandLand.disc_of(PackDig.POSE)
	_sun.position = disc
	_sun.modulate.a = 0.0
	_sun.visible = true
	_sun.repaint()
	await _stop_time(pile, piles, grains)
	var figure := await _gather(pile, grains)
	await _fall(pile, figure, grains)
	mouse_filter = Control.MOUSE_FILTER_STOP
	await dismissed
	await _go_back(pile, piles)


## ほかの山が暗くなり、舞っていた砂が宙で止まる。
func _stop_time(pile: DigPile, piles: Array[DigPile], grains: SandGrains) -> void:
	SoundBank.play(SoundBank.Sfx.SIG_FREEZE)
	var palette := SandPalette.today()
	var spray := SandGrains.spray(
		HOVERING, [palette.sand_hi, palette.accent], Vector2(110.0, 20.0), Vector2(0.0, -260.0)
	)
	spray.spread = Vector2(420.0, 260.0)
	spray.life = 1.4
	grains.burst(pile.peak(), spray)
	var tween := create_tween().set_parallel(true)
	tween.tween_method(_darken, 0.0, 1.0, DARK_SECONDS)
	for other in piles:
		if other != pile:
			tween.tween_property(other, "modulate", DARK, DARK_SECONDS)
	await tween.finished
	grains.set_process(false)
	await get_tree().create_timer(STOP_SECONDS).timeout


## 山の砂が逆さに空へ昇り、砂時計の形に集まる。
func _gather(pile: DigPile, grains: SandGrains) -> SandFigure:
	SoundBank.play(SoundBank.Sfx.LEGEND_RISE)
	var palette := SandPalette.today()
	var disc := _sun.position
	var tall := _radius() * FIGURE
	var figure := SandFigure.make(
		SandShape.of(CardLibrary.find_by_id(SHAPE_CARD)),
		tall,
		[palette.sand_hi, palette.accent, palette.sand_low],
		Vector2.ZERO,
		pile.peak() - disc,
		REACH
	)
	figure.position = disc
	figure.gather = 0.0
	add_child(figure)
	var tween := create_tween().set_parallel(true).set_trans(Tween.TRANS_CUBIC)
	tween.tween_property(figure, "gather", 1.0, GATHER_SECONDS).set_ease(Tween.EASE_IN_OUT)
	tween.tween_method(pile.grow, 1.0, 0.0, GATHER_SECONDS * 0.7).set_ease(Tween.EASE_IN)
	tween.tween_property(_sun, "modulate:a", 1.0, GATHER_SECONDS)
	await tween.finished
	grains.clear()
	await get_tree().create_timer(HOLD_SECONDS).timeout
	return figure


## 砂が一度に落ちて、札が日の前に立つ。
func _fall(pile: DigPile, figure: SandFigure, grains: SandGrains) -> void:
	SoundBank.play(SoundBank.Sfx.LEGEND)
	figure.blow_toward(Vector2.ZERO, DROP)
	var hue := RarityPaint.color(CardEnums.Rarity.LEGENDARY)
	var spray := SandGrains.spray(
		BURST,
		[hue, hue.lightened(0.45), SandPalette.today().sand_hi],
		Vector2(60.0, 90.0),
		Vector2(0.0, -160.0)
	)
	spray.spread = Vector2(640.0, 460.0)
	spray.life = 1.2
	spray.gravity = 520.0
	grains.burst(_sun.position, spray)
	_card.show_card(pile.card, pile.tile.unit * BIG)
	_card.pivot_offset = _card.size * 0.5
	_card.position = _card_at() - _card.size * 0.5
	_card.scale = Vector2.ONE * POP
	_card.modulate.a = 0.0
	_card.visible = true
	_title.position = PORTRAIT_TITLE_AT if _portrait else TITLE_AT
	_title.modulate.a = 0.0
	_title.visible = true
	_title.repaint()
	var tween := create_tween().set_parallel(true).set_ease(Tween.EASE_OUT)
	tween.tween_property(figure, "loose", 1.0, FALL_SECONDS)
	tween.tween_property(_card, "modulate:a", 1.0, FALL_SECONDS * 0.4)
	tween.tween_property(_card, "scale", Vector2.ONE, FALL_SECONDS).set_trans(Tween.TRANS_BACK)
	tween.tween_property(_title, "modulate:a", 1.0, FALL_SECONDS)
	await tween.finished
	figure.queue_free()


func _go_back(pile: DigPile, piles: Array[DigPile]) -> void:
	var home := pile.card_rect()
	var small := home.size.x / _card.size.x
	var tween := create_tween().set_parallel(true)
	tween.set_ease(Tween.EASE_IN_OUT).set_trans(Tween.TRANS_CUBIC)
	tween.tween_property(_card, "position", home.get_center() - _card.size * 0.5, RETURN_SECONDS)
	tween.tween_property(_card, "scale", Vector2.ONE * small, RETURN_SECONDS)
	tween.tween_property(_title, "modulate:a", 0.0, RETURN_SECONDS * 0.5)
	tween.tween_property(_sun, "modulate:a", 0.0, RETURN_SECONDS)
	tween.tween_method(_darken, 1.0, 0.0, RETURN_SECONDS)
	for other in piles:
		if other != pile:
			tween.tween_property(other, "modulate", Color.WHITE, RETURN_SECONDS)
	await tween.finished
	pile.stand()
	SoundBank.play(SoundBank.Sfx.PLACE_HEAVY)
	for part: CanvasItem in [_card, _title, _sun]:
		part.visible = false


func _darken(value: float) -> void:
	light.call(Color.WHITE.lerp(DARK, value))


func _card_at() -> Vector2:
	return PORTRAIT_CARD_AT if _portrait else CARD_AT


func _radius() -> float:
	return SandLand.disc_radius_of(PackDig.POSE)


func _paint_title(shape: PaintedShape) -> void:
	var px := PORTRAIT_TITLE_PX if _portrait else TITLE_PX
	var color := RarityPaint.color(CardEnums.Rarity.LEGENDARY).lightened(0.35)
	SandText.title(shape, TITLE, Vector2.ZERO, px, color, 0.0, HORIZONTAL_ALIGNMENT_CENTER)


## 日を橙金に染める。
func _paint_sun(shape: PaintedShape) -> void:
	var ci := shape.get_canvas_item()
	var hue := RarityPaint.color(CardEnums.Rarity.LEGENDARY)
	var radius := Vector2.ONE * _radius()
	UiKit.glow(ci, Vector2.ZERO, radius * SUN_GLOW, Color(hue, SUN_GLOW_ALPHA))
	var stops := [[0.0, hue.lightened(0.45)], [1.0, hue]]
	UiKit.vgrad(ci, UiKit.ellipse(Vector2.ZERO, radius), stops)
