class_name HomeLayout
extends RefCounted
## ホームの置き場所と字の大きさ(Architecture.md 10.24節)。横と縦で1組ずつ持つ。
## 位置は基準解像度の画面の上。字を置く点は、どれも足元の線の上。

## 横の3列(空の右2つと、砂の3つが同じ列に乗る)。
const MARGIN := 56.0
const GUTTER := 44.0
const COLUMN := 360.0
const COLUMN_STEP := COLUMN + GUTTER
## 板を押し込む深さと砂の量を決めた、板の高さ。
const PRESS_TALL := 112.0

var portrait := false

## 板「対戦する」。下端は手前の砂に埋まる。
var plank := Rect2(44.0, 438.0, 1192.0, 112.0)
var plank_font := 62
var plank_tracking := 6.0
var plank_note := 18
## 副題を置く、板の左端からの位置。負なら見出しの下。
var plank_note_x := COLUMN_STEP + MARGIN - 44.0

## 段位(板の左上からの位置)。徽章の中心の左端・段位名の線。
var rank_at := Vector2(COLUMN_STEP * 2.0 + MARGIN - 44.0, 53.0)
var rank_name := Vector2(68.0, -1.0)
var rank_font := 24
var rank_note := 13
## シーズンの残り日数を、板の右端から(横)/ 段位名の下の2行目に(縦)置く。
var rank_right := 12.0

## 今日の砂時計の足元と高さ。
var glass_at := Vector2(192.0, 446.0)
var glass_height := 336.0
var glass_touch := Vector2(220.0, 320.0)
## 今日のカードの名。横は縦書きの1字目の上端の中央、縦は小見出しの足元。
var card_at := Vector2(402.0, 144.0)
var card_font := 28
var card_note := 14

var header_y := 48.0
var header_icon := 28.0
var header_gap := 60.0
var header_right := 1216.0
var money_font := 24
var money_note := 14
var banner_font := 14

## ミッションとソロモード。左上は見出しの中心の高さ。
var mission := Rect2(MARGIN + COLUMN_STEP, 142.0, COLUMN, 236.0)
var solo := Rect2(MARGIN + COLUMN_STEP * 2.0, 142.0, COLUMN, 236.0)
var head_font := 30
var body_font := 18
var note_font := 14
var row_top := 62.0
var row_step := 76.0
## 越えた関門の粒。
var light_area := Rect2(4.0, 74.0, COLUMN - 40.0, 0.0)

## 砂の小物。
var prop_size := Vector2(134.0, 104.0)
var prop_head := 30
var prop_note := 16
var prop_text_x := 18.0


static func of(is_portrait: bool) -> HomeLayout:
	var made := HomeLayout.new()
	if is_portrait:
		made._stand_up()
	return made


func _stand_up() -> void:
	portrait = true
	plank = Rect2(24.0, 706.0, 672.0, 148.0)
	plank_font = 66
	plank_tracking = 4.0
	plank_note = 20
	plank_note_x = -1.0
	rank_at = Vector2(368.0, 50.0)
	rank_name = Vector2(68.0, -4.0)
	rank_font = 28
	rank_note = 20
	glass_at = Vector2(176.0, 716.0)
	glass_height = 470.0
	glass_touch = Vector2(300.0, 440.0)
	card_at = Vector2(40.0, 158.0)
	card_font = 36
	card_note = 20
	header_y = 64.0
	header_icon = 38.0
	header_gap = 78.0
	header_right = 674.0
	money_font = 32
	money_note = 20
	banner_font = 22
	mission = Rect2(372.0, 158.0, 320.0, 240.0)
	solo = Rect2(372.0, 438.0, 320.0, 224.0)
	head_font = 34
	body_font = 24
	note_font = 20
	row_step = 78.0
	light_area = Rect2(4.0, 56.0, 290.0, 0.0)
	prop_size = Vector2(164.0, 126.0)
	prop_head = 38
	prop_note = 24
	prop_text_x = 26.0


func prop_at(index: int) -> Vector2:
	if portrait:
		return Vector2(48.0, 878.0 + 129.0 * index)
	return Vector2(MARGIN + COLUMN_STEP * index - 6.0, 580.0)


## 小物と見出しを合わせた、押せる範囲。
func prop_area(index: int) -> Rect2:
	var at := prop_at(index)
	return Rect2(at, Vector2(720.0 - at.x * 2.0 if portrait else COLUMN + 6.0, prop_size.y))


## 板を押し込む深さと砂の量の倍率。選ぶ画面の板も、同じ深さにするためこれを使う。
func press_zoom() -> float:
	return plank.size.y / PRESS_TALL
