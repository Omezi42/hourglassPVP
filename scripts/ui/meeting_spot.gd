class_name MeetingSpot
extends RefCounted
## 相手が決まったところで、器が立つ場所(GameDesign.md 11章)。待機画面とルームマッチの部屋が器をここへ動かし、対局の前の場面
## (`CardMatchOpening`)が同じ場所から続ける。対局の部品を起動時に読み込まないよう、ここだけを分けて持つ。

## 待機画面が最後に取る地形の姿。
const POSE := "wait_found"
const HEADLINE := "対戦相手が見つかりました!"
## 器はどちらもサンドの形(相手のデッキのカードを対局の前に明かさないため)。
const VESSEL := SandPalette.DEFAULT_KEY
## 立っているときの、上と下の部屋の砂。
const SAND := Vector2(0.58, 0.42)
## 器の台を砂へ埋める深さ。
const BURY := 8.0

## 手前の砂の上端。
var ground := 592.0
## [0] が自分、[1] が相手。
var foot_x: Array[float] = [440.0, 840.0]
var height := 372.0
var headline_at := Vector2(640.0, 64.0)
var headline_px := 32


static func of(portrait: bool) -> MeetingSpot:
	var spot := MeetingSpot.new()
	if portrait:
		spot.ground = 900.0
		spot.foot_x = [190.0, 530.0]
		spot.height = 384.0
		spot.headline_at = Vector2(360.0, 138.0)
		spot.headline_px = 38
	return spot


## 器の原点(足元の中央)。`seat` は 0 が自分、1 が相手(`MeetingPlate.Seat`)。
func foot(seat := 0) -> Vector2:
	return Vector2(foot_x[seat], ground + BURY)


func write_headline(item: CanvasItem) -> void:
	var color := SandPalette.today().text
	var middle := HORIZONTAL_ALIGNMENT_CENTER
	SandText.title(item, HEADLINE, headline_at, headline_px, color, 1.0, middle)
