class_name CardMatchLogLook
extends RefCounted
## 対局ログの長さと字の大きさ。横と縦で1組ずつ(GameDesign.md 9章「結果とログ」「縦の対局画面」)。

var screen := Vector2(1280.0, 720.0)
## 地の模様・丸・印を、横の何倍で描くか。
var grow := 1.0
## 見出しの帯の高さと、字の足元の線。
var head := 92.0
var head_base := 52.0
var title_px := 34
var hp_name_px := 17
var hp_px := 28
var close_size := Vector2(120.0, 44.0)
var close_px := 19
## 閉じる板の外まで押せる高さ。
var close_reach := 0.0
## 地層の左の字・手の並び・右の字の置き場所。
var left := 56.0
var flow_from := 196.0
var flow_to := 1086.0
var right := 1232.0
## 「ターンN」と「あなたの番」の、地層の上端からの足元の線。
var number_base := 46.0
var number_px := 16
var whose_base := 72.0
var whose_px := 22
## 動いたHPの前と後。`hp_below` なら左の「あなたの番」の下、でなければ右の端。
var hp_below := false
var before_base := 46.0
var before_px := 16
var after_px := 26
var hp_step := 54.0
## 器の高さ・名前・起きたこと。
var vessel := 66.0
var name_px := 17
var note_px := 15
## 矢印の幅・手と手のあき・1手の中の器どうしのあき。
var arrow := 54.0
var move_gap := 54.0
var cell_gap := 10.0
var pad_top := 20.0
var pad_bottom := 14.0
var row_gap := 8.0
## 何もしていないターンの、手の並びの高さ。
var idle := 48.0


static func of(portrait: bool) -> CardMatchLogLook:
	var look := CardMatchLogLook.new()
	if not portrait:
		return look
	look.screen = Vector2(ScreenOrientation.PORTRAIT_SIZE)
	look.grow = 1.35
	look.head = 124.0
	look.head_base = 70.0
	look.title_px = 38
	look.hp_name_px = 21
	look.hp_px = 34
	look.close_size = Vector2(140.0, 62.0)
	look.close_px = 24
	look.close_reach = 5.0
	look.left = 26.0
	look.flow_from = 178.0
	look.flow_to = 694.0
	look.right = 688.0
	look.number_base = 44.0
	look.number_px = 20
	look.whose_base = 74.0
	look.whose_px = 24
	look.hp_below = true
	look.before_base = 114.0
	look.before_px = 20
	look.hp_step = 31.0
	look.vessel = 74.0
	look.name_px = 22
	look.note_px = 20
	look.arrow = 52.0
	look.move_gap = 34.0
	look.cell_gap = 13.5
	look.pad_bottom = 16.0
	look.row_gap = 12.0
	look.idle = 65.0
	return look


func row() -> float:
	return vessel + (name_px + note_px) * CardMatchLogCell.LEADING
