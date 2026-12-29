extends Control
## ショートの、対局画面の上へ重ねる字(Architecture.md 10.20節)。空の見出し・読み上げの字幕の板・題字。
## 画面の下の2割はYouTubeとXの部品に隠れるため、読ませる物は `BRAND_Y` より上へ置く。

## ゲームに入れてある見出しの明朝は使う字だけに削ってあるため、見出しが字を選ばないよう元の書体を使う。
const HEAD_FONT_PATH := "res://tools/shorts/fonts/ZenOldMincho-Black.ttf"
const LEFT := 46.0
const HEAD_TOP := 66.0
const HEAD_LEADING := 1.04
const HEAD_ROOM := 628.0
const HEAD_SHADOW := [Vector2(0, 4), Vector2(3, 3), Vector2(-3, 3)]
const HEAD_SHADOW_ALPHA := 0.75
const TRACKING := 2.0
const CAPTION := Rect2(-20, 890, 760, 114)
const CAPTION_LIP := 12.0
const CAPTION_PX := 46
const CAPTION_ROOM := 640.0
const CAPTION_LEADING := 1.22
const BRAND := "砂時計アリーナ"
const BRAND_NOTE := "ブラウザで無料"
const CREDIT := "VOICEVOX:ずんだもん"
const BRAND_Y := 1050.0
const BRAND_PX := 34
const BRAND_NOTE_AT := Vector2(314, 1047)
const CREDIT_AT := Vector2(674, 1047)
const NOTE_PX := 22
const CREDIT_PX := 18
const HP_LABEL := "相手のHP"
const HP_LABEL_AT := Vector2(48, 322)
const STOCK_AT := Vector2(582, 310)
const STOCK_PX := 22
const STOCK_LEADING := 28.0
const BASELINE := 0.36
const FADE_SECONDS := 0.14
## 大きく出して消える数字(何回目の攻撃か)。
const COUNT_AT := Vector2(610, 270)
const COUNT_PX := 150
const COUNT_SECONDS := 0.6
const COUNT_RISE := 50.0
const OUTLINE := 0.12
## 3択の印。
const PICK_RADIUS := 28.0
const PICK_PX := 40
const PICK_LABEL_PX := 28
const PICK_LETTERS := ["A", "B", "C"]
const PICK_FADED := 0.3
const PICK_EDGE := 22.0
const PICK_LABEL_LIFT := 14.0
const TAG_PX := 30
const CROSS_AT := Vector2(590, 200)
const CROSS_REACH := 50.0
const CROSS_WIDTH := 18.0

## 見出しの行。[字, 大きさ, 強調か]。
var head: Array = []
var caption := ""
## 相手のHPの見出しの濃さ(カードへ寄る間は消す)。
var hp_alpha := 1.0
## 使えるマナと反転の残り(とどめ問題だけ)。溝の右へ1行ずつ書く。
var stock: Array = []
## 3択。[{"at": 画面の位置, "label": 語}]。`picked` は選んだ番号(まだなら -1)。
var picks: Array = []
var picked := -1
## 外れの印の大きさ(0で出さない)。
var cross := 0.0
## 駒の数字に添える名前。[文字, 数字の脇の位置, 位置が文字の右端か]
var tags: Array = []
var tag_px := TAG_PX

var _head_font := FontFile.new()
var _head_alpha := 1.0
var _caption_alpha := 1.0
var _count := ""
var _count_age := COUNT_SECONDS
var _accent := false


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_head_font.load_dynamic_font(HEAD_FONT_PATH)


func _process(delta: float) -> void:
	_count_age += delta
	queue_redraw()


## 最初の1つはすぐ出す(冒頭のコマがそのままサムネイルと、繰り返しのつなぎ目になるため)。
func set_head(rows: Array) -> void:
	if rows == head:
		return
	if not head.is_empty():
		create_tween().tween_property(self, "_head_alpha", 1.0, FADE_SECONDS).from(0.0)
	head = rows


## [ ] は強調、| は改行。
func set_caption(text: String) -> void:
	if text == caption:
		return
	if caption != "":
		create_tween().tween_property(self, "_caption_alpha", 1.0, FADE_SECONDS).from(0.0)
	caption = text


func count(text: String, accent := false) -> void:
	_count = text
	_accent = accent
	_count_age = 0.0


func mark_wrong() -> void:
	create_tween().tween_property(self, "cross", 1.0, FADE_SECONDS).from(0.0)


func _draw() -> void:
	var palette := SandPalette.today()
	_draw_head(palette)
	SandText.line(self, HP_LABEL, HP_LABEL_AT, NOTE_PX, Color(palette.soft, hp_alpha))
	for i in stock.size():
		var at := STOCK_AT + Vector2(0.0, STOCK_LEADING * i)
		_outlined(stock[i], at, STOCK_PX, palette.text, palette.plate_low)
	_draw_picks(palette)
	_draw_tags(palette)
	_draw_cross()
	_draw_count(palette)
	SandSlab.draw_plank(get_canvas_item(), CAPTION, palette, CAPTION_LIP)
	_draw_caption(palette)
	SandText.title(self, BRAND, Vector2(LEFT, BRAND_Y), BRAND_PX, palette.ink, TRACKING)
	SandText.line(self, BRAND_NOTE, BRAND_NOTE_AT, NOTE_PX, palette.ink_soft)
	SandText.line(self, CREDIT, CREDIT_AT, CREDIT_PX, palette.ink_soft, HORIZONTAL_ALIGNMENT_RIGHT)


func _draw_head(palette: SandPalette) -> void:
	var y := HEAD_TOP
	for row: Array in head:
		var text: String = row[0]
		var px: int = row[1]
		var width := _head_font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
		px = int(px * minf(1.0, HEAD_ROOM / width))
		y += px * HEAD_LEADING
		var at := Vector2(LEFT, y)
		for shift: Vector2 in HEAD_SHADOW:
			var shade := Color(palette.plate_low, HEAD_SHADOW_ALPHA * _head_alpha)
			draw_string(_head_font, at + shift, text, HORIZONTAL_ALIGNMENT_LEFT, -1, px, shade)
		var color := palette.accent.lightened(0.2) if row[2] else palette.text
		var ink := Color(color, _head_alpha)
		draw_string(_head_font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, px, ink)


func _draw_caption(palette: SandPalette) -> void:
	var rows := caption.split("|", false)
	var px := CAPTION_PX
	for row in rows:
		px = mini(px, SandText.fit(_plain(row), CAPTION_PX, CAPTION_ROOM))
	var leading := px * CAPTION_LEADING
	var y := CAPTION.get_center().y + px * BASELINE - (rows.size() - 1) * leading * 0.5
	for row in rows:
		var x := size.x * 0.5 - SandText.width_of(_plain(row), px) * 0.5
		var strong := false
		for part in row.replace("]", "[").split("["):
			var color := palette.accent.lightened(0.25) if strong else palette.text
			x += SandText.line(self, part, Vector2(x, y), px, Color(color, _caption_alpha))
			strong = not strong
		y += leading


func _draw_count(palette: SandPalette) -> void:
	var k := _count_age / COUNT_SECONDS
	if k >= 1.0:
		return
	var px := int(COUNT_PX * (1.0 + 0.5 * maxf(0.0, 1.0 - k * 7.0)))
	var at := COUNT_AT - Vector2(0.0, COUNT_RISE * (1.0 - pow(1.0 - k, 3.0)))
	var color := palette.accent.lightened(0.2) if _accent else palette.text
	_outlined(_count, at, px, Color(color, 1.0 - k * k), palette.plate_low, true)


func _draw_picks(palette: SandPalette) -> void:
	for i in picks.size():
		var at: Vector2 = picks[i]["at"]
		var alpha := 1.0 if picked < 0 or picked == i else PICK_FADED
		var radius := PICK_RADIUS * (1.25 if picked == i else 1.0)
		draw_circle(at, radius + 4.0, Color(palette.plate_low, alpha), true, -1.0, true)
		draw_circle(at, radius, Color(palette.sand_hi, alpha), true, -1.0, true)
		var letter := at + Vector2(0.0, PICK_PX * BASELINE)
		SandText.line(
			self,
			PICK_LETTERS[i],
			letter,
			PICK_PX,
			Color(palette.ink, alpha),
			HORIZONTAL_ALIGNMENT_CENTER
		)
		if picked < 0 and picks[i]["label"] != "":
			_draw_pick_label(picks[i]["label"], at, palette)


## 手の名前を印の上に置く。画面の端からはみ出すぶんは内側へ寄せる。
func _draw_pick_label(text: String, at: Vector2, palette: SandPalette) -> void:
	var half := SandText.width_of(text, PICK_LABEL_PX) * 0.5
	var x := clampf(at.x, PICK_EDGE + half, size.x - PICK_EDGE - half)
	var pen := Vector2(x, at.y - PICK_RADIUS - PICK_LABEL_LIFT)
	_outlined(text, pen, PICK_LABEL_PX, palette.text, palette.plate_low, true)


func _draw_tags(palette: SandPalette) -> void:
	for tag: Array in tags:
		var at: Vector2 = tag[1] + Vector2(0.0, tag_px * BASELINE)
		if tag[2]:
			at.x -= SandText.width_of(tag[0], tag_px)
		_outlined(tag[0], at, tag_px, palette.text, palette.plate_low)


func _draw_cross() -> void:
	if cross <= 0.0:
		return
	for side: float in [-1.0, 1.0]:
		var arm := Vector2(CROSS_REACH, CROSS_REACH * side) * cross
		draw_line(CROSS_AT - arm, CROSS_AT + arm, SandPalette.health, CROSS_WIDTH, true)


func _outlined(
	text: String, at: Vector2, px: int, color: Color, edge: Color, centered := false
) -> void:
	var font := TextGlyphs.ui_font()
	var pen := at
	if centered:
		pen.x -= SandText.width_of(text, px) * 0.5
	var rim := int(px * OUTLINE) + 4
	draw_string_outline(
		font, pen, text, HORIZONTAL_ALIGNMENT_LEFT, -1, px, rim, Color(edge, color.a)
	)
	draw_string(font, pen, text, HORIZONTAL_ALIGNMENT_LEFT, -1, px, color)


static func _plain(text: String) -> String:
	return text.replace("[", "").replace("]", "")
