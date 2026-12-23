class_name SandGo
extends SandTap
## 黒い板の端に嵌まった、砂色の「いま押す1手」(「挑む」「保存する」)。押せないときは板に沈んだ色になり、
## 理由を添える。

const TRACKING := 8.0
const NOTE_DROP := 40.0
const TITLE_BASE := 6.0
const LONE_DROP := 0.36
const SINK := 3.0
const LIGHTEN := 0.16
const DARKEN := 0.10
const OFF_ALPHA := 0.45
const OFF_NOTE_ALPHA := 0.9

var title := ""
var title_px := 46
## 添える1行。`note_x` が負なら題の下の中央、0以上なら右端からその幅だけ内側へ右寄せ。
var note := ""
var note_px := 15
var note_x := -1.0
## 1行を下に添えるときの、面の中央から測った題と1行の足元。
var title_base := TITLE_BASE
var note_base := NOTE_DROP
var tracking := TRACKING
## 取り返せない1手。砂色の面にせず、赤い字にする。
var danger := false
## 左の辺の傾き。
var slant := 0.0
## 字を置く高さ(下の端が砂に埋まるとき)。0なら面の高さいっぱい。
var text_height := 0.0


func _draw() -> void:
	var palette := SandPalette.today()
	var corners := PackedVector2Array(
		[Vector2(slant, 0.0), Vector2(size.x, 0.0), size, Vector2(0.0, size.y)]
	)
	var light := LIGHTEN * _hover * (1.0 - _press)
	var high := palette.sand_hi.lightened(light)
	var low := palette.sand_mid.lightened(light)
	if disabled or danger:
		high = palette.plate_top.lightened(light)
		low = palette.plate_top.darkened(DARKEN)
	elif _press > 0.0:
		high = high.darkened(DARKEN * _press)
		low = low.darkened(DARKEN * _press)
	ShapePaint.polygon(get_canvas_item(), corners, PackedColorArray([high, high, low, low]))
	var ink := palette.text if disabled else palette.ink
	if danger:
		ink = SandPalette.danger
	var middle := HORIZONTAL_ALIGNMENT_CENTER
	var tall := text_height if text_height > 0.0 else size.y
	var center := Vector2((size.x + slant) * 0.5, tall * 0.5 + SINK * _press)
	var below := note_x < 0.0 and not note.is_empty()
	var at := center + Vector2(0.0, title_base if below else title_px * LONE_DROP)
	var title_ink := Color(ink, OFF_ALPHA) if disabled else ink
	SandText.title(self, title, at, title_px, title_ink, tracking, middle)
	var note_ink := Color(ink, OFF_NOTE_ALPHA) if disabled else ink
	if below:
		SandText.line(self, note, center + Vector2(0.0, note_base), note_px, note_ink, middle)
	elif not note.is_empty():
		var right := Vector2(size.x - note_x, at.y)
		SandText.line(self, note, right, note_px, note_ink, HORIZONTAL_ALIGNMENT_RIGHT)
