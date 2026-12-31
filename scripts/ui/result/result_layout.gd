class_name ResultLayout
extends RefCounted
## 結果の場面の並べ方(GameDesign.md 9章「結果とログ」/ Architecture.md 10.24節)。横と縦で組が違うだけ。
## 座標は基準解像度の画面の上の位置。字の位置は足元の線で持つ。

const LANDSCAPE_POSE := "res://resources/sand_poses/result.tres"
const PORTRAIT_POSE := "res://resources/sand_poses/result_portrait.tres"
## 小さな板を同じ幅で並べる枚数。
const EVEN_PLANKS := 2

static var _landscape: ResultLayout
static var _portrait: ResultLayout

var portrait := false
var screen_size := Vector2(1280, 720)
var pose_path := LANDSCAPE_POSE
## 器の足元(板の上)と高さ。
var foot := Vector2(664, 465)
var vessel_height := 352.0
## 板がせり上がる前に、器が立っている砂の高さ。
var sand_y := 566.0

## 主の板。小さな板が減ったぶんは `small_*` の並びから決める。
var plank := Rect2(44, 470, 1192, 96)
var small_size := Vector2(204, 96)
var small_gap := 14.0
## 板の字を置く高さ(板の下は砂に埋まる)。
var plank_text := 92.0
var main_font := 50
var main_note_font := 17
var small_font := 21

## 勝敗の字のまわり。
var head_align := HORIZONTAL_ALIGNMENT_LEFT
var head_at := Vector2(50, 254)
var head_font := 176
var head_tracking := 14.0
var head_room := 400.0
var framed_head_room := 356.0
## 所属のある結果(パズル・ソロモード)は、上へ1行入るぶん字を小さくする。
var framed_head_at := Vector2(52, 218)
var framed_head_font := 108
var eyebrow_at := Vector2(56, 104)
var eyebrow_font := 18
var line_at := Vector2(60, 314)
var framed_line_at := Vector2(56, 268)
var line_font := 20
var line_pitch := 40.0
var value_font := 64
var value_drop := 84.0
var line_room := 400.0

## 両者のHP(名前と数字)。
var score_at: Array[Vector2] = [Vector2(940, 186), Vector2(1100, 186)]
var score_align := HORIZONTAL_ALIGNMENT_LEFT
var score_stacked := true
var score_name_font := 18
var score_font := 72
var score_drop := 68.0
var score_room := 140.0

## ランクマッチの段位と★。横は器の横(段位名の左端)、縦は勝敗の下の1行(中央)。
var rank_at := Vector2(940, 330)
var rank_font := 20

## 手前の砂の上。
var gold_at := Vector2(56, 668)
var gold_font := 72
var gold_unit_font := 22
var gold_room := 560.0
var note_at := Vector2(1224, 664)
var note_align := HORIZONTAL_ALIGNMENT_RIGHT
var note_font := 17
var note_pitch := 26.0
var note_room := 600.0
## 砂に書くヒントの範囲。
var words_rect := Rect2(56, 592, 1168, 116)
## 砂に並べる札とアイコンの範囲と、そのときの小さな行の置き場所。
var gift_rect := Rect2(400, 598, 824, 100)
var gift_align := BoxContainer.ALIGNMENT_END
var gift_font := 20
var gift_note_at := Vector2(60, 704)
var gift_note_align := HORIZONTAL_ALIGNMENT_LEFT
var tray_head_font := 16
var tray_font := 20


static func current() -> ResultLayout:
	return portrait_layout() if ScreenOrientation.is_portrait() else landscape_layout()


static func landscape_layout() -> ResultLayout:
	if _landscape == null:
		_landscape = ResultLayout.new()
	return _landscape


static func portrait_layout() -> ResultLayout:
	if _portrait == null:
		_portrait = _make_portrait()
	return _portrait


static func _make_portrait() -> ResultLayout:
	var l := ResultLayout.new()
	l.portrait = true
	l.screen_size = Vector2(720, 1280)
	l.pose_path = PORTRAIT_POSE
	l.foot = Vector2(360, 833)
	l.vessel_height = 400.0
	l.sand_y = 1072.0
	l.plank = Rect2(24, 838, 672, 124)
	l.small_size = Vector2(326, 100)
	l.small_gap = 20.0
	l.plank_text = 124.0
	l.main_font = 56
	l.main_note_font = 22
	l.small_font = 26
	l.head_align = HORIZONTAL_ALIGNMENT_CENTER
	l.head_at = Vector2(360, 204)
	l.head_font = 160
	l.head_tracking = 12.0
	l.head_room = 660.0
	l.framed_head_room = 660.0
	l.framed_head_at = Vector2(360, 180)
	l.framed_head_font = 112
	l.eyebrow_at = Vector2(360, 72)
	l.eyebrow_font = 24
	l.line_at = Vector2(360, 262)
	l.framed_line_at = Vector2(360, 236)
	l.line_font = 26
	l.line_pitch = 44.0
	l.value_font = 68
	l.value_drop = 78.0
	l.line_room = 660.0
	l.score_at = [Vector2(676, 890), Vector2(676, 930)]
	l.score_align = HORIZONTAL_ALIGNMENT_RIGHT
	l.score_stacked = false
	l.score_name_font = 26
	l.score_font = 26
	l.score_room = 260.0
	l.rank_at = Vector2(360, 314)
	l.rank_font = 24
	l.gold_at = Vector2(40, 1184)
	l.gold_font = 84
	l.gold_unit_font = 28
	l.gold_room = 640.0
	l.note_at = Vector2(40, 1226)
	l.note_align = HORIZONTAL_ALIGNMENT_LEFT
	l.note_font = 23
	l.note_pitch = 32.0
	l.note_room = 640.0
	l.words_rect = Rect2(40, 1104, 640, 164)
	l.gift_rect = Rect2(40, 1200, 640, 68)
	l.gift_align = BoxContainer.ALIGNMENT_BEGIN
	l.gift_font = 22
	l.gift_note_at = Vector2(680, 1130)
	l.gift_note_align = HORIZONTAL_ALIGNMENT_RIGHT
	l.tray_head_font = 22
	l.tray_font = 25
	return l


## 小さな板が `count` 枚のときの、主の板の範囲。縦は小さな板が無ければ砂まで伸ばす。
func plank_rect(count: int) -> Rect2:
	var rect := plank
	if portrait:
		if count == 0:
			rect.size.y = sand_y - rect.position.y
		return rect
	rect.size.x -= (small_size.x + small_gap) * mini(count, EVEN_PLANKS)
	return rect


## 小さな板の範囲。`words` は板ごとの字の幅。3枚からは、帯の幅を変えずに字の長さで分ける
## (横は主の板が器の下から外れず、縦は長い字が縮まないように)。
func small_rects(words: Array[float]) -> Array[Rect2]:
	var count := words.size()
	var strip := _small_strip(count)
	var room := strip.size.x - small_gap * (count - 1)
	var total := 0.0
	for word in words:
		total += word
	var rects: Array[Rect2] = []
	var x := strip.position.x
	for word in words:
		var width := room / count
		if count > EVEN_PLANKS:
			width = word + (room - total) / count
		rects.append(Rect2(x, strip.position.y, width, strip.size.y))
		x += width + small_gap
	return rects


## 小さな板を並べる帯。横は主の板の右、縦は下。
func _small_strip(count: int) -> Rect2:
	if portrait:
		var top := plank.end.y + small_gap + 4.0
		return Rect2(plank.position.x, top, plank.size.x, small_size.y)
	var left := plank_rect(count).end.x + small_gap
	return Rect2(left, plank.position.y, plank.end.x - left, small_size.y)
