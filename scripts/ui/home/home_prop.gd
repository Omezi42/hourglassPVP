class_name HomeProp
extends SandTap
## 砂に半分埋もれた小物と、右に見出しといまの状態(GameDesign.md 9章)。デッキ編集 / 砂時計図鑑 / ショップの入口。
##
## 小物は板と同じ黒い面に、今日の砂を象嵌したものとして描く。砂に埋まる高さで切り、切り口へ砂を寄せる。
## 絵の座標は `DESIGN` の中の形そのもので、置き場所の大きさへ縮尺を掛ける。

enum Kind { CARDS, BOOK, CHEST }

const DESIGN := Vector2(134.0, 104.0)
## 絵のうち砂の上に出る割合と、切る枠の余白。
const SHOWN := 0.90
const CLIP_MARGIN := Vector2(30.0, 24.0)
const BASELINE := 0.36
const TITLE_TRACKING := 1.0
const TITLE_DROP := 2.0
const NOTE_DROP := 16.0
const PRESS_SINK := 2.5
const HOVER_SHIFT := 4.0
const LINE_DROP := 9.0
const LINE_WIDTH := 1.5
## 状態が外の理由で変わったときに光らせる尺。
const FLASH_SECONDS := 0.9
## 触れたときに1度だけ流す動き(カードを揃え直す)の尺。
const PLAY_SECONDS := 0.34
## 切り口へ寄せる砂。小物の幅に対する、砂の物差し(`SandFoot`)の高さと、中心のずれ。
const BANK := 1.12
const BANK_SHIFT := -0.02

## カード: 扇の開き足し / 揃え直すときに寄せる量 / 揃えた後の揺れ。
const CARDS := [
	[Vector2(36.0, 62.0), -0.36], [Vector2(98.0, 60.0), 0.34], [Vector2(67.0, 52.0), -0.03]
]
const CARD_SPREAD := 0.20
const CARD_GATHER := 0.65
const CARD_SNAP := 0.07
const CARD_RISE := 5.0
## 本: 表紙の右の縁が手前へ起きる量。
const BOOK_OPEN := Vector2(-15.0, 6.0)
## 宝箱: 蓋がさらに開く量と、漏れる光。
const CHEST_LIFT := 8.0
const CHEST_RAYS := 5

var kind := Kind.CARDS
var title := ""
var _note := ""
var _layout: HomeLayout
var _clip := Control.new()
var _bank := SandFoot.new(SandFoot.Part.DRIFT)
var _play := 1.0
var _flash := 0.0
var _play_tween: Tween
var _flash_tween: Tween


static func make(what: Kind, name: String) -> HomeProp:
	var prop := HomeProp.new()
	prop.kind = what
	prop.title = name
	return prop


func _init() -> void:
	super()
	_clip.clip_contents = true
	_clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_clip.draw.connect(_draw_object)
	add_child(_clip)
	add_child(_bank)
	felt.connect(_clip.queue_redraw)
	mouse_entered.connect(_start_play)


func arrange(layout: HomeLayout, index: int, ground: SandGround) -> void:
	_layout = layout
	var area := layout.prop_area(index)
	position = area.position
	size = area.size
	var box := layout.prop_size
	_clip.position = -CLIP_MARGIN
	_clip.size = Vector2(box.x + CLIP_MARGIN.x * 2.0, CLIP_MARGIN.y + box.y * SHOWN)
	_clip.queue_redraw()
	var foot := Vector2(box.x * (0.5 + BANK_SHIFT), box.y * SHOWN)
	_bank.settle(ground, position + foot, foot, box.x * BANK, 1.0)
	queue_redraw()


## 状態の1行。前と違う文になったら、その行だけ短く光らせる(押さなくても変わったと分かるように)。
func show_note(text: String) -> void:
	var changed := not _note.is_empty() and _note != text
	_note = text
	queue_redraw()
	if not changed or not is_visible_in_tree():
		return
	if _flash_tween != null and _flash_tween.is_valid():
		_flash_tween.kill()
	_flash_tween = create_tween()
	_flash_tween.tween_method(_set_flash, 1.0, 0.0, FLASH_SECONDS)


func _start_play() -> void:
	if disabled or not is_inside_tree():
		return
	if _play_tween != null and _play_tween.is_valid():
		return
	_play_tween = create_tween()
	_play_tween.tween_method(_set_play, 0.0, 1.0, PLAY_SECONDS)


func _set_play(value: float) -> void:
	_play = value
	_clip.queue_redraw()


func _set_flash(value: float) -> void:
	_flash = value
	queue_redraw()


func _draw() -> void:
	if _layout == null:
		return
	var palette := SandPalette.today()
	var head := _layout.prop_head
	var px := _layout.prop_note
	var x := _layout.prop_size.x + _layout.prop_text_x + _hover * HOVER_SHIFT
	var y := size.y * 0.5 + TITLE_DROP + (0.0 if _layout.portrait else TITLE_DROP)
	y += _press * PRESS_SINK
	var width := SandText.title(self, title, Vector2(x, y), head, palette.ink, TITLE_TRACKING)
	if _hover > 0.0:
		var bar := Rect2(x, y + LINE_DROP - 1.0, width * _hover, LINE_WIDTH)
		draw_rect(bar, Color(palette.ink_soft, _hover))
	var color := palette.ink_soft.lerp(SandPalette.health, _flash * 0.8)
	var foot := Vector2(x, y + px + NOTE_DROP - TITLE_DROP)
	var room := size.x - x
	SandText.line(self, _note, foot, px, color, HORIZONTAL_ALIGNMENT_LEFT, room)


func _draw_object() -> void:
	if _layout == null:
		return
	var zoom := minf(_layout.prop_size.x / DESIGN.x, _layout.prop_size.y / DESIGN.y)
	var at := CLIP_MARGIN + Vector2(0.0, _press * PRESS_SINK)
	_clip.draw_set_transform(at, 0.0, Vector2(zoom, zoom))
	match kind:
		Kind.CARDS:
			_draw_cards()
		Kind.BOOK:
			_draw_book()
		Kind.CHEST:
			_draw_chest()
	_clip.draw_set_transform_matrix(Transform2D.IDENTITY)


func _shape(points: PackedVector2Array, top: Color, low: Color, edge := 0.0) -> void:
	var ci := _clip.get_canvas_item()
	UiKit.vgrad(ci, points, [[0.0, top], [1.0, low]], true)
	if edge > 0.0:
		UiKit.stroke(ci, points, SandPalette.today().plate_low, edge)


func _shade(points: PackedVector2Array, by: Vector2) -> void:
	var cast := PackedVector2Array()
	for point in points:
		cast.append(point + by)
	UiKit.fill(_clip.get_canvas_item(), cast, Color(SandPalette.today().ink, 0.29))


static func _tilted(
	center: Vector2, side: Vector2, angle: float, corner: float
) -> PackedVector2Array:
	var turned := PackedVector2Array()
	for point in UiKit.rr(Rect2(-side * 0.5, side), corner):
		turned.append(center + point.rotated(angle))
	return turned


static func _glyph(center: Vector2, half: Vector2, angle: float) -> PackedVector2Array:
	var waist := half.x * 0.14
	var turned := PackedVector2Array()
	for point: Vector2 in [
		Vector2(-half.x, -half.y),
		Vector2(half.x, -half.y),
		Vector2(waist, 0.0),
		Vector2(half.x, half.y),
		Vector2(-half.x, half.y),
		Vector2(-waist, 0.0),
	]:
		turned.append(center + point.rotated(angle))
	return turned


## 扇に開いた3枚。触れると一度寄せて揃え直し(しゃかっ)、少し広く開いて止まる。
func _draw_cards() -> void:
	var palette := SandPalette.today()
	var gather := sin(PI * _play)
	var spread := (1.0 + CARD_SPREAD * _hover) * (1.0 - CARD_GATHER * gather)
	var snap := sin(PI * 3.0 * _play) * (1.0 - _play) * CARD_SNAP
	var front: Vector2 = CARDS[2][0]
	for i in CARDS.size():
		var center: Vector2 = front + ((CARDS[i][0] as Vector2) - front) * spread
		var angle: float = CARDS[i][1] * spread + snap * signf(CARDS[i][1])
		if i == 2:
			center.y -= gather * CARD_RISE
		_draw_card(center, angle, i == 2, palette)


func _draw_card(center: Vector2, angle: float, front: bool, palette: SandPalette) -> void:
	var outer := _tilted(center, Vector2(56.0, 84.0), angle, 5.0)
	_shade(outer, Vector2(3.0, 4.0))
	_shape(outer, palette.sand_hi, palette.sand_low, 2.0)
	_shape(_tilted(center, Vector2(49.0, 77.0), angle, 3.0), palette.plate_top, palette.plate_low)
	var line := _tilted(center, Vector2(41.0, 69.0), angle, 2.0)
	UiKit.stroke(_clip.get_canvas_item(), line, Color(palette.accent, 0.55), 1.2)
	if front:
		var glyph := _glyph(center + Vector2(0.0, -6.0).rotated(angle), Vector2(11, 17), angle)
		_shape(glyph, palette.sand_hi, palette.sand_mid)


## 斜めから見た本。触れると表紙の右の縁が手前へ起き、下の紙が見える。
func _draw_book() -> void:
	var palette := SandPalette.today()
	var ci := _clip.get_canvas_item()
	var top_left := Vector2(26.0, 14.0)
	var top_right := Vector2(98.0, 4.0)
	var low_right := Vector2(106.0, 98.0)
	var low_left := Vector2(34.0, 106.0)
	var thick := Vector2(16.0, 5.0)
	_shade(
		PackedVector2Array([top_left, top_right + thick, low_right + thick, low_left]),
		Vector2(5.0, 6.0)
	)
	_shape(
		PackedVector2Array([top_right, top_right + thick, low_right + thick, low_right]),
		palette.text,
		palette.sand_hi,
		1.6
	)
	for k in 4:
		var along := thick * (k + 1) / 5.0
		_clip.draw_line(top_right + along, low_right + along, Color(palette.ink_soft, 0.45), 1.0)
	if _hover > 0.0:
		var page := PackedVector2Array([top_left, top_right, low_right, low_left])
		_shape(page, palette.text, palette.sand_hi, 1.6)
		top_right += BOOK_OPEN * _hover * Vector2(1.0, -1.0)
		low_right += BOOK_OPEN * _hover
	var cover := PackedVector2Array([top_left, top_right, low_right, low_left])
	_shape(cover, palette.plate_top, palette.plate_low, 2.0)
	var middle := (top_left + low_right) * 0.5
	var ring := PackedVector2Array()
	for point in cover:
		ring.append(middle + (point - middle) * 0.82)
	UiKit.stroke(ci, ring, palette.accent, 1.8)
	_clip.draw_line(
		top_left.lerp(top_right, 0.13),
		low_left.lerp(low_right, 0.13),
		Color(palette.accent, 0.5),
		1.5
	)
	var narrow := 1.0 - 0.18 * _hover
	var glyph := _glyph(middle + Vector2(3.0, -6.0), Vector2(15.0 * narrow, 23.0), -0.11)
	_shape(glyph, palette.sand_hi, palette.sand_mid)


## 蓋が少し開いた宝箱。触れるともう少し開き、中の砂の光が漏れる。
func _draw_chest() -> void:
	var palette := SandPalette.today()
	var ci := _clip.get_canvas_item()
	var lift := Vector2(0.0, -CHEST_LIFT * _hover)
	_shade(UiKit.rr(Rect2(12.0, 50.0, 110.0, 60.0), 3.0), Vector2(6.0, 4.0))
	var lid := PackedVector2Array(
		[
			Vector2(14, 48),
			Vector2(20, 18) + lift,
			Vector2(30, 9) + lift,
			Vector2(104, 9) + lift,
			Vector2(114, 18) + lift,
			Vector2(120, 48),
		]
	)
	_shape(lid, palette.plate_top, palette.plate_low, 2.0)
	var lining := PackedVector2Array()
	for point in lid:
		lining.append(Vector2(67.0, 36.0) + (point - Vector2(67.0, 36.0)) * 0.87)
	UiKit.stroke(ci, lining, Color(palette.accent, 0.7), 1.6)
	var glow := Vector2(60.0, 34.0) * (1.0 + 0.35 * _hover)
	UiKit.glow(ci, Vector2(67.0, 44.0), glow, Color(palette.accent, 0.55 + 0.35 * _hover))
	_draw_rays(palette)
	var pile := PackedVector2Array(
		[
			Vector2(16, 56),
			Vector2(22, 46),
			Vector2(42, 41),
			Vector2(64, 37),
			Vector2(88, 40),
			Vector2(111, 46),
			Vector2(118, 56),
		]
	)
	_shape(pile, palette.sand_hi, palette.sand_low)
	_shape(UiKit.rr(Rect2(12.0, 52.0, 110.0, 60.0), 3.0), palette.plate_top, palette.plate_low, 2.0)
	_shape(UiKit.rr(Rect2(10.0, 50.0, 114.0, 8.0), 2.0), palette.sand_hi, palette.sand_low, 1.4)
	for x: float in [26.0, 98.0]:
		var band := UiKit.rr(Rect2(x, 58.0, 10.0, 54.0), 0.5)
		_shape(band, palette.sand_mid, palette.sand_low)
	_shape(UiKit.rr(Rect2(57.0, 56.0, 20.0, 22.0), 3.0), palette.sand_hi, palette.sand_low, 1.4)
	UiKit.fill(ci, UiKit.ellipse(Vector2(67.0, 65.0), Vector2(3.0, 3.0)), palette.plate_low)
	var slot := PackedVector2Array(
		[Vector2(65.6, 66), Vector2(68.4, 66), Vector2(69.4, 73), Vector2(64.6, 73)]
	)
	UiKit.fill(ci, slot, palette.plate_low)


func _draw_rays(palette: SandPalette) -> void:
	if _hover <= 0.0:
		return
	var from := Vector2(67.0, 44.0)
	for i in CHEST_RAYS:
		var angle := (float(i) / (CHEST_RAYS - 1) - 0.5) * 1.7
		var reach_to := Vector2(0.0, -58.0 * _hover).rotated(angle)
		var side := reach_to.orthogonal().normalized() * 5.0
		(
			ShapePaint
			. polygon(
				_clip.get_canvas_item(),
				PackedVector2Array([from, from + reach_to - side, from + reach_to + side]),
				PackedColorArray(
					[
						Color(palette.accent, 0.5 * _hover),
						Color(palette.accent, 0.0),
						Color(palette.accent, 0.0),
					]
				)
			)
		)
