class_name ShopGood
extends SandTap
## 砂に並ぶ品1つ(GameDesign.md 21章)。品の絵・名前・価格(持っていれば「所持済み」)。
## 買えない品だけを暗くする。押すと、日の前の見本がその品に替わる。

const OWNED := "所持済み"
const PRICE := "%s%s"
const DIM := 0.5
const RISE := 4.0
const SINK := 2.0
const NAME_DROP := 1.45
const PRICE_DROP := 1.35
const RING := 3.0
const RING_GAP := 5.0
const RING_SECONDS := 0.12
const RING_SEGMENTS := 48
## アイコンの丸(絵の枠の高さに対する比)。
const MEDAL := 0.46
const SHADOW := Vector2(0.9, 0.16)
const SHADOW_ALPHA := 0.4
## 布の見本の、奥の辺のすぼまり。
const MAT_LEAN := 0.07
const MAT_TALL := 0.74

var kind := ShopCatalog.Kind.ICON
var id := ""
var _picture := Vector2.ZERO
var _px := 13
var _owned := false
var _ring := 0.0
var _body := PaintedShape.new(_paint_body)
var _tween: Tween


func _init(p_kind: ShopCatalog.Kind, p_id: String) -> void:
	super()
	kind = p_kind
	id = p_id
	add_child(_body)
	felt.connect(func() -> void: _body.position.y = SINK * _press - RISE * _hover * (1.0 - _press))


## `picture` は絵の枠、`px` は名前と価格の字。
func fit(p_size: Vector2, picture: Vector2, px: int) -> void:
	size = p_size
	custom_minimum_size = p_size
	_picture = picture
	_px = px
	refresh()


## 持っているか・買えるかを読み直す。
func refresh() -> void:
	_owned = AccountService.owns(kind, id)
	var short := AccountService.currency() < ShopCatalog.price(kind, id)
	_body.modulate = Color.WHITE
	if short and not _owned:
		_body.modulate = SandPalette.today().far_shade.lerp(Color.WHITE, DIM)
	_body.repaint()
	queue_redraw()


func choose(on: bool, moving := true) -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()
	if not moving or not on:
		_set_ring(1.0 if on else 0.0)
		return
	_tween = create_tween().set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	_tween.tween_method(_set_ring, 0.0, 1.0, RING_SECONDS)


## 絵の範囲(画面の上)。
func picture_rect() -> Rect2:
	return Rect2(global_position + _area().position * get_global_transform().get_scale(), _picture)


func _area() -> Rect2:
	return Rect2(Vector2((size.x - _picture.x) * 0.5, RING + RING_GAP), _picture)


func _set_ring(value: float) -> void:
	_ring = value
	queue_redraw()


func _draw() -> void:
	var palette := SandPalette.today()
	var ci := get_canvas_item()
	var area := _area()
	var foot := Vector2(area.get_center().x, area.end.y)
	var shade := Color(palette.plate_low, SHADOW_ALPHA)
	UiKit.glow(ci, foot, area.size * Vector2(SHADOW.x * 0.5, SHADOW.y), shade)
	if _ring > 0.0:
		_draw_ring(ci, area)
	var middle := HORIZONTAL_ALIGNMENT_CENTER
	var at := Vector2(size.x * 0.5, area.end.y + _px * NAME_DROP)
	SandText.line(self, ShopCatalog.item_name(kind, id), at, _px, palette.ink, middle, size.x)
	at.y += _px * PRICE_DROP
	var amount := CurrencyRules.amount_text(ShopCatalog.price(kind, id))
	var words := OWNED if _owned else PRICE % [amount, CurrencyRules.CURRENCY_NAME]
	SandText.line(self, words, at, _px, palette.ink_soft, middle, size.x)


func _draw_ring(ci: RID, area: Rect2) -> void:
	var tone := Color(SandPalette.select, _ring)
	if kind == ShopCatalog.Kind.ICON:
		var radius := area.size.y * MEDAL + RING_GAP
		UiPaint.draw_ellipse_ring(
			ci, area.get_center(), Vector2.ONE * radius, tone, RING, RING_SEGMENTS
		)
		return
	var outline := UiKit.rr(area.grow(RING_GAP * 0.6), SandSlab.CORNER)
	outline.append(outline[0])
	ShapePaint.polyline(ci, outline, tone, RING, true)


func _paint_body(shape: PaintedShape) -> void:
	var area := _area()
	match kind:
		ShopCatalog.Kind.EMOTE:
			EmoteBubble.paint(shape, area, EmoteLibrary.get_emote_text(id), _px)
		ShopCatalog.Kind.PLAYMAT:
			var tall := area.size.x * SandMat.FLAT.y / SandMat.FLAT.x / MAT_TALL
			var box := Rect2(area.position.x, area.get_center().y - tall * 0.5, area.size.x, tall)
			var lean := Vector2(box.size.x * MAT_LEAN, 0.0)
			var corners := PackedVector2Array(
				[
					box.position + lean,
					Vector2(box.end.x, box.position.y) - lean,
					box.end,
					Vector2(box.position.x, box.end.y),
				]
			)
			SandMat.paint(shape, id, corners)
		_:
			ShopMedal.paint(shape, id, area.get_center(), area.size.y * MEDAL)
