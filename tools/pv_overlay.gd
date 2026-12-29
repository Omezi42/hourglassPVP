extends "res://tools/shorts/short_overlay.gd"
## 紹介PVの、画面の上へ重ねる字(Architecture.md 10.20節)。見出し・駒の数字に添える名前・最後の題字の下の行だけを出す。
## 縦の見出しはショートと同じ空の上、横は左の空(1体だけの場面)か相手の砂丘の左(対局の場面)へ置く。

const WIDE_LEFT := 64.0
const WIDE_LEADING := 1.16
## 見出しの上端と、使える幅。1体だけの場面と、対局の場面。
const WIDE_TOP := Vector2(52.0, 92.0)
const WIDE_ROOM := Vector2(560.0, 416.0)
const END_AT := Vector2(640.0, 638.0)
const END_PX := 34
const END_URL_AT := Vector2(640.0, 682.0)
const END_URL_PX := 21
const TALL_END_AT := Vector2(360.0, 1100.0)
const TALL_END_PX := 46
const TALL_END_URL_AT := Vector2(360.0, 1154.0)
const TALL_END_URL_PX := 25
const TALL_CREDIT_AT := Vector2(360.0, 1206.0)
const CREDIT_UNDER_HEAD := Vector2(674.0, 262.0)
const SIGN_AT := Vector2(24.0, 1016.0)
const SIGN_PX := 22
const SIGN_CREDIT_AT := Vector2(696.0, 1014.0)

var wide := false
## 対局の場面か。
var in_match := false
## 対局画面の映し方。「相手のHP」の字は溝に付いて動く。
var camera := Transform2D.IDENTITY
## 最後のカットの字。[遊び方, URL]
var ending: Array = []
var ending_alpha := 0.0
## 題字と読み上げの表記を、画面の下の端へ小さく出しておくか。
var signed := false
## 読み上げの表記だけを、見出しの下の右端へ出すか。
var credit := false


## 前の見出しが消えたコマから薄く始める(濃さの動きは次のコマからのため、そのままでは1コマだけ濃く出る)。
func set_head(rows: Array) -> void:
	var fades := not head.is_empty() and rows != head
	super.set_head(rows)
	if fades:
		_head_alpha = 0.0


func _draw() -> void:
	var palette := SandPalette.today()
	if wide:
		_draw_wide_head(palette)
	else:
		_draw_head(palette)
		if hp_alpha > 0.0:
			var at := camera * HP_LABEL_AT
			SandText.line(self, HP_LABEL, at, NOTE_PX, Color(palette.soft, hp_alpha))
	_draw_tags(palette)
	_draw_ending(palette)
	if credit:
		var soft := Color(palette.soft, _head_alpha)
		SandText.line(self, CREDIT, CREDIT_UNDER_HEAD, CREDIT_PX, soft, HORIZONTAL_ALIGNMENT_RIGHT)
	if signed:
		var right := HORIZONTAL_ALIGNMENT_RIGHT
		SandText.title(self, BRAND, SIGN_AT, SIGN_PX, palette.ink, TRACKING)
		SandText.line(self, CREDIT, SIGN_CREDIT_AT, CREDIT_PX, palette.ink_soft, right)


func _draw_wide_head(palette: SandPalette) -> void:
	var y := WIDE_TOP[int(in_match)]
	var left := HORIZONTAL_ALIGNMENT_LEFT
	for row: Array in head:
		var width := _head_font.get_string_size(row[0], left, -1, row[1]).x
		var px := int(row[1] * minf(1.0, WIDE_ROOM[int(in_match)] / width))
		y += px * WIDE_LEADING
		var at := Vector2(WIDE_LEFT, y)
		var shade := Color(palette.plate_low, HEAD_SHADOW_ALPHA * _head_alpha)
		for shift: Vector2 in HEAD_SHADOW:
			draw_string(_head_font, at + shift, row[0], left, -1, px, shade)
		var color := palette.accent.lightened(0.2) if row[2] else palette.text
		draw_string(_head_font, at, row[0], left, -1, px, Color(color, _head_alpha))


func _draw_ending(palette: SandPalette) -> void:
	if ending.is_empty():
		return
	var ink := Color(palette.ink, ending_alpha)
	var soft := Color(palette.ink_soft, ending_alpha)
	var middle := HORIZONTAL_ALIGNMENT_CENTER
	var at := END_AT if wide else TALL_END_AT
	var url_at := END_URL_AT if wide else TALL_END_URL_AT
	SandText.line(self, ending[0], at, END_PX if wide else TALL_END_PX, ink, middle)
	SandText.line(self, ending[1], url_at, END_URL_PX if wide else TALL_END_URL_PX, soft, middle)
	if not wide:
		SandText.line(self, CREDIT, TALL_CREDIT_AT, CREDIT_PX, soft, middle)
