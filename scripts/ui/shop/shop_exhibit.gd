class_name ShopExhibit
extends Control
## 選んだ品を、対局と同じ砂の上に置いて見せる(GameDesign.md 21章)。アイコンは紋章と名札、エモートは紋章から出る
## 吹き出し、プレイマットは敷いた布と駒。名札・吹き出し・布は、対局の画面と同じ部品で描く。

const POSE := "shelf"
## 見本を載せる砂(奥から数えて)。
const GROUND := 0
const MEDAL_AT := Vector3(218.0, 354.0, 86.0)
const SPEAKER_AT := Vector3(140.0, 372.0, 62.0)
const BUBBLE_AT := Vector2(228.0, 388.0)
const BUBBLE_PX := 44
const TAG_AT := Vector2(402.0, 274.0)
const TAG_SCALE := 1.36
const MAT: Array[Vector2] = [
	Vector2(120.0, 292.0), Vector2(1160.0, 292.0), Vector2(1236.0, 434.0), Vector2(44.0, 434.0)
]
const MAT_TALL := 104.0
const PORTRAIT_MEDAL_AT := Vector3(142.0, 556.0, 94.0)
const PORTRAIT_SPEAKER_AT := Vector3(112.0, 586.0, 72.0)
const PORTRAIT_BUBBLE_AT := Vector2(204.0, 560.0)
const PORTRAIT_BUBBLE_PX := 35
const PORTRAIT_TAG_AT := Vector2(258.0, 476.0)
const PORTRAIT_TAG_SCALE := 1.36
const PORTRAIT_MAT: Array[Vector2] = [
	Vector2(92.0, 470.0), Vector2(628.0, 470.0), Vector2(684.0, 642.0), Vector2(36.0, 642.0)
]
const PORTRAIT_MAT_TALL := 116.0
## 名札のうち、見せる範囲(帯の左上から)。右端の山札とマナは映さない。
const TAG := Rect2(6.0, 10.0, 318.0, 114.0)
## 布の上に立てる駒と、布の横幅の中での場所。
const PIECES := {"sand": 0.24, "shield": 0.5, "dash": 0.76}
const PIECE_ROW := 0.8
const HOP := 9.0
const HOP_SECONDS := 0.22

var _kind := ShopCatalog.Kind.ICON
var _id := ""
var _portrait := false
var _mat := SandMat.new()
var _shade := SandFoot.new(SandFoot.Part.SHADOW)
var _medal := PaintedShape.new(_paint_medal)
var _drift := SandFoot.new(SandFoot.Part.DRIFT)
var _bubble := PaintedShape.new(_paint_bubble)
var _tag := Control.new()
## 帯は画面の上の位置で組まれるので、受け皿のほうをずらして名札だけを映す。
var _slip := Control.new()
var _band := MatchInfoBand.new()
var _pieces := Control.new()
var _tween: Tween


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	for part: Control in [_tag, _slip, _pieces, _band]:
		part.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tag.clip_contents = true
	_tag.size = TAG.size
	_tag.add_child(_slip)
	_slip.add_child(_band)
	for part: CanvasItem in [_mat, _pieces, _shade, _medal, _drift, _tag, _bubble]:
		add_child(part)


func show_item(kind: ShopCatalog.Kind, id: String, portrait: bool) -> void:
	_kind = kind
	_id = id
	_portrait = portrait
	var mat := kind == ShopCatalog.Kind.PLAYMAT
	for part: Control in [_shade, _drift]:
		part.visible = not mat
	_medal.visible = not mat
	_pieces.visible = mat
	_tag.visible = kind == ShopCatalog.Kind.ICON
	_bubble.visible = kind == ShopCatalog.Kind.EMOTE
	_mat.mat_id = id if mat else PlaymatLibrary.NONE_ID
	var ground := SandLand.ground_of(POSE, GROUND)
	if mat:
		_spread(ground)
		return
	var spot := _spot()
	var foot := Vector2(spot.x, spot.y + spot.z)
	_shade.settle(ground, foot, foot, spot.z * 2.0, 1.0)
	_drift.settle(ground, foot, foot, spot.z * 2.0, 1.0)
	_medal.repaint()
	_bubble.repaint()
	if _tag.visible:
		_write_tag(ground)


## 選んだ瞬間、品が小さく跳ねる。
func hop() -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_tween = create_tween()
	_tween.tween_method(_rise, 0.0, 1.0, HOP_SECONDS)


## 見本の中ほど(画面の上)。払った砂金が流れ込む先。
func heart() -> Vector2:
	if _kind == ShopCatalog.Kind.PLAYMAT:
		var corners := PORTRAIT_MAT if _portrait else MAT
		return (corners[0] + corners[2]) * 0.5
	var spot := _spot()
	return Vector2(spot.x, spot.y)


func _rise(gone: float) -> void:
	var up := -HOP * sin(gone * PI)
	for part: Node2D in [_medal, _bubble]:
		part.position.y = up
	_pieces.position.y = up


## 紋章の中心(xy)と半径(z)。
func _spot() -> Vector3:
	if _kind == ShopCatalog.Kind.EMOTE:
		return PORTRAIT_SPEAKER_AT if _portrait else SPEAKER_AT
	return PORTRAIT_MEDAL_AT if _portrait else MEDAL_AT


func _write_tag(ground: SandGround) -> void:
	_tag.position = PORTRAIT_TAG_AT if _portrait else TAG_AT
	_tag.scale = Vector2.ONE * (PORTRAIT_TAG_SCALE if _portrait else TAG_SCALE)
	_band.place(MatchBandPlan.own(false), ground.text, ground.text_soft)
	_slip.position = -_band.position - TAG.position
	_band.display_name = AccountService.display_name_or_default()
	_band.title_id = AccountService.title_id()
	_band.icon_id = _id
	_band.show_full_hp()
	_band.queue_redraw()


func _spread(ground: SandGround) -> void:
	var corners := PackedVector2Array(PORTRAIT_MAT if _portrait else MAT)
	_mat.lay(ground, corners)
	for child in _pieces.get_children():
		child.queue_free()
	var tall := PORTRAIT_MAT_TALL if _portrait else MAT_TALL
	for id: String in PIECES:
		var row_from := corners[0].lerp(corners[3], PIECE_ROW)
		var row_to := corners[1].lerp(corners[2], PIECE_ROW)
		var foot := row_from.lerp(row_to, PIECES[id])
		var shade := SandFoot.new(SandFoot.Part.SHADOW)
		shade.settle(ground, foot, foot, tall, 1.0)
		_pieces.add_child(shade)
		var vessel := HourglassVessel.new()
		_pieces.add_child(vessel)
		vessel.show_form(id, tall, tall * ScreenOrientation.pixel_scale())
		vessel.position = foot
		var card := CardLibrary.find_by_id(id)
		vessel.pour_stats(card.initial_health(), card.initial_attack, card.total_sand)


func _paint_medal(shape: PaintedShape) -> void:
	var spot := _spot()
	var icon := _id if _kind == ShopCatalog.Kind.ICON else AccountService.icon_id()
	ShopMedal.paint(shape, icon, Vector2(spot.x, spot.y), spot.z)


func _paint_bubble(shape: PaintedShape) -> void:
	var words := EmoteLibrary.get_emote_text(_id) if _bubble.visible else ""
	if words.is_empty():
		return
	var px := PORTRAIT_BUBBLE_PX if _portrait else BUBBLE_PX
	var at := PORTRAIT_BUBBLE_AT if _portrait else BUBBLE_AT
	var area := EmoteBubble.area_of(words, px)
	EmoteBubble.paint(shape, Rect2(at - Vector2(0.0, area.y), area), words, px)
