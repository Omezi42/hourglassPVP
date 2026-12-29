class_name GoodPiece
extends SandTap
## 並んだ見た目の品1つ(アイコン・プレイマット・エモート)。絵と、要るときだけ下に1行。選んでいる印は水色の輪。
## ショップの砂(`ShopGood`)とアカウント画面の空が使う。

const RISE := 4.0
const SINK := 2.0
const CAPTION_DROP := 1.5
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
## 絵の下の1行。空なら出さない。
var caption := "":
	set(value):
		caption = value
		queue_redraw()
## 暗い空の上に並べるか、砂の上か。
var on := SandWord.On.SAND
var _picture := Vector2.ZERO
var _px := 13
var _ring := 0.0
var _body := PaintedShape.new(_paint_body)
var _tween: Tween


func _init(p_kind: ShopCatalog.Kind, p_id: String) -> void:
	super()
	kind = p_kind
	id = p_id
	add_child(_body)
	felt.connect(func() -> void: _body.position.y = SINK * _press - RISE * _hover * (1.0 - _press))


## `picture` は絵の枠、`px` は下の1行の字。
func fit(p_size: Vector2, picture: Vector2, px: int) -> void:
	size = p_size
	custom_minimum_size = p_size
	_picture = picture
	_px = px
	_body.repaint()
	queue_redraw()


func choose(picked: bool, moving := true) -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()
	if not moving or not picked:
		_set_ring(1.0 if picked else 0.0)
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
	if caption.is_empty():
		return
	var at := Vector2(size.x * 0.5, area.end.y + _px * CAPTION_DROP)
	var ink := palette.ink if on == SandWord.On.SAND else palette.text
	SandText.line(self, caption, at, _px, ink, HORIZONTAL_ALIGNMENT_CENTER, size.x)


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
			var words := EmoteLibrary.get_emote_text(id)
			var room := area.size.x - EmoteBubble.BUBBLE_PADDING.x * 1.5
			EmoteBubble.paint(shape, area, words, SandText.fit(words, _px, room))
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
			if id == PlaymatLibrary.NONE_ID:
				_paint_bare(shape, corners)
			else:
				SandMat.paint(shape, id, corners)
		_:
			ShopMedal.paint(shape, id, area.get_center(), area.size.y * MEDAL)


## 「なし」の絵。何も敷かない、砂のままの地面。
static func _paint_bare(shape: PaintedShape, corners: PackedVector2Array) -> void:
	var palette := SandPalette.today()
	var sand := [[0.0, palette.sand_low], [1.0, palette.sand_mid]]
	UiKit.vgrad(shape.get_canvas_item(), corners, sand)
