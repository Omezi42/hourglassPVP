class_name CardMatchLayout
extends RefCounted
## 対局画面の座標の組(GameDesign.md 9章「対局画面」「縦の対局画面」/ Architecture.md 4.7節)。
## 横(1280x720)と縦(720x1280)の2組を持ち、`CardMatchArrange` がいまの組で部品を置き直す。
## 対局画面への参照を持たない描画部品(固有演出・攻撃の段取り)は `current()` を読む。
## 情報帯の中の座標は `MatchBandPlan` が持つ。

## 盤面を覆う暗幕(マリガン・結果パネル)の濃さと、現れる時間。2画面で同じ値にそろえる。
const OVERLAY_DIM_ALPHA := 0.78
const OVERLAY_DIM_FADE := 0.3
const HAND_GAP := 8.0
## 相手の場6枠だけをわずかに縮小して奥行きを出す。数字と名前は手前の列と同じ大きさに保つ。
const FOE_ROW_SCALE := 0.92
## 反転ボタンは選んだ駒の名前の行の下へ、キーワードの行の席へ出す(GameDesign.md 9章)。
const FLIP_BUTTON_GAP := 2.0

const PORTRAIT_SIDE := 10.0
## 縦の文字は720幅の基準で本文24px・小さい見出し20pxを目安にする(GameDesign.md 9章「縦画面」)。
const PORTRAIT_PIECE_SCALE := 0.975
const PORTRAIT_STAT_SCALE := 1.10
## 縦は隣の駒と近いため、数字を内側へ寄せる。
const PORTRAIT_STAT_SPREAD := 0.225
## 文字の大きさ「大」で場の数字へ掛ける倍率。縦は隣の駒の数字と触れない上限。
const PORTRAIT_STAT_LARGE_FACTOR := 1.1
const PORTRAIT_LABEL_SCALE := 1.44
const PORTRAIT_HISTORY_TILES := 3
## 手札の札は重ねた扇にして大きく見せる。
const PORTRAIT_HAND_SCALE := 1.35
const PORTRAIT_DETAIL_SCALE := 1.6
## 盤面へ重ねる文字の部品(実況・エモート・墓地の一覧)。
const PORTRAIT_TEXT_SCALE := 1.5
## 選んだ手札の札を飛び出させる量。
const PORTRAIT_HAND_SELECT_LIFT := 40.0
## 誘導対局の帯: 相手のHPの行の下(相手のマナの行と直前の手の列)へ重ねる。
const PORTRAIT_TUTORIAL_SCALE := 1.5
const PORTRAIT_TUTORIAL_BAND := Rect2(8.0, 108.0, 704.0, 112.0)
const PORTRAIT_LOG_SCALE := 1.4

static var _landscape: CardMatchLayout
static var _portrait: CardMatchLayout
static var _current: CardMatchLayout

var portrait := false
var screen_size := Vector2.ZERO
## 地形の姿(`SandPose`)。
var pose_path := ""
## 12枠が立つ範囲。まん中を手番の板が横切る。
var table_rect := Rect2()
## 手番の板と、その上の部品。
var rail_rect := Rect2()
var flip_mark_rect := Rect2()
var coin_rect := Rect2()
var clock_rect := Rect2()
var turn_end_rect := Rect2()
## 相手が出した札を開いて読ませる所。
var reveal_center := Vector2.ZERO
## 対象選択の案内(板の中央)。
var prompt_rect := Rect2()
## 手札を並べる範囲と、札の上端。
var hand_area := Rect2()
var hand_top := 0.0
## 手札を両端の下がった扇に並べるか(縦)。
var hand_fan := false
## 盤面の6枠。駒の大きさは `CardView.BOARD_SIZE_PX` のまま、`piece_scale` を中心から掛ける。
## 相手と自分で、左端の駒の足元と隣までの間隔を分けて持つ。
var foe_foot := Vector2.ZERO
var own_foot := Vector2.ZERO
var foe_pitch := 0.0
var own_pitch := 0.0
var piece_scale := 1.0
var stat_scale := 1.0
var stat_spread := CardView.STAT_SPREAD
var label_scale := 1.0
## 反転ボタンの大きさと字。
var flip_button_size := Vector2(92, 28)
var flip_button_font := 17
var flip_button_reach := Vector2.ZERO
## 手札の札と詳細パネルの縮尺。
var hand_scale := 1.0
var detail_scale := 1.0
var text_scale := 1.0
var hand_select_lift := 0.0
## 誘導対局の帯(画面座標の位置と、縮尺を掛ける前の大きさ)と縮尺。
var tutorial_band_position := Vector2.ZERO
var tutorial_band_size := Vector2.ZERO
var tutorial_scale := 1.0
## 直前の手の1件目の字の左下と、次の1件への送り。
var history_position := Vector2.ZERO
var history_step := Vector2.ZERO
var history_font := 17
var history_small_font := 13
var history_tiles := 0
## 遠征の札。
var plaque_rect := Rect2()
## 打点アシストの見出しの左下。
var assist_position := Vector2.ZERO
var assist_font := 14
## 右下の「メニュー」。再生中は同じ席へ「戻る」を置く。
var menu_rect := Rect2()
var menu_font := 15
## 再生の操作の中心と、1段に並べる数。
var replay_center := Vector2.ZERO
var replay_columns := 0
var replay_scale := 1.0
## 対象選択の案内の字。
var prompt_font := 19
var prompt_small_font := 14
var version_position := Vector2.ZERO
var version_font := 12
## バージョンを右揃えにするか(「メニュー」の左へ置く横)。
var version_right := false
## マリガンの一群(見出し〜確定ボタン)の上端と、札の間隔。
var mulligan_top := 0.0
var mulligan_card_gap := 0.0
## ログのパネルと文字の大きさ(0ならテーマの既定)。
var log_panel_size := Vector2.ZERO
var log_scale := 1.0


static func current() -> CardMatchLayout:
	if _current == null:
		_current = landscape()
	return _current


static func choose(is_portrait: bool) -> CardMatchLayout:
	_current = portrait_set() if is_portrait else landscape()
	return _current


static func landscape() -> CardMatchLayout:
	if _landscape == null:
		_landscape = _make_landscape()
	return _landscape


static func portrait_set() -> CardMatchLayout:
	if _portrait == null:
		_portrait = _make_portrait()
	return _portrait


## 文字の大きさ「大」のとき、場の攻撃力・体力の数字へ掛ける倍率。
func stat_text_factor() -> float:
	if not TextSize.is_large():
		return 1.0
	return PORTRAIT_STAT_LARGE_FACTOR if portrait else TextSize.factor()


func row_scale(opponent: bool) -> float:
	return piece_scale * (FOE_ROW_SCALE if opponent else 1.0)


func row_pitch(opponent: bool) -> float:
	return foe_pitch if opponent else own_pitch


## 盤面の1枠の足元。
func slot_foot(opponent: bool, slot: int) -> Vector2:
	var first := foe_foot if opponent else own_foot
	return first + Vector2(slot * row_pitch(opponent), 0.0)


## 盤面の1枠の左上(縮める前の大きさ基準)。縮尺は枠の中心から掛かるため、足元が合う位置を逆算する。
func slot_position(opponent: bool, slot: int) -> Vector2:
	var half := CardView.BOARD_SIZE_PX * 0.5
	var foot := Vector2(half.x, CardView.FOOT_Y)
	return slot_foot(opponent, slot) - half - (foot - half) * row_scale(opponent)


## 手番の板の高さ。
func rail_y() -> float:
	return rail_rect.get_center().y


static func _make_landscape() -> CardMatchLayout:
	var l := CardMatchLayout.new()
	l.screen_size = Vector2(ScreenOrientation.LANDSCAPE_SIZE)
	l.pose_path = "res://resources/sand_poses/match.tres"
	l.rail_rect = Rect2(0, 292, 1280, 58)
	l.flip_mark_rect = Rect2(0, 292, 372, 58)
	l.coin_rect = Rect2(396, 302, 124, 34)
	l.prompt_rect = Rect2(526, 292, 330, 54)
	l.clock_rect = Rect2(860, 292, 98, 54)
	l.turn_end_rect = Rect2(980, 292, 300, 58)
	l.table_rect = Rect2(190, 84, 900, 474)
	l.reveal_center = Vector2(640, 232)
	l.foe_pitch = 142.0
	l.own_pitch = 156.0
	var first := (MatchState.BOARD_SIZE - 1) * 0.5
	var middle := l.screen_size.x * 0.5
	l.foe_foot = Vector2(middle - first * l.foe_pitch, 234.0)
	l.own_foot = Vector2(middle - first * l.own_pitch, 486.0)
	l.hand_area = Rect2(300, 544, 700, 172)
	l.hand_top = 556.0
	l.history_position = Vector2(56, 122)
	l.history_step = Vector2(0, 46)
	l.history_tiles = CardMatchActionHistory.MAX_ITEMS
	l.plaque_rect = Rect2(28, 372, 150, 74)
	l.assist_position = Vector2(846, 28)
	l.menu_rect = Rect2(1136, 676, 88, 32)
	l.version_position = Vector2(1124, 698)
	l.version_right = true
	l.tutorial_band_position = CardMatchTutorial.BAND_RECT.position
	l.tutorial_band_size = CardMatchTutorial.BAND_RECT.size
	l.replay_center = Vector2(middle, 319.0)
	l.replay_columns = CardMatchReplay.CONTROLS
	l.mulligan_top = 110.0
	l.mulligan_card_gap = CardMatchMulligan.CARD_GAP
	l.log_panel_size = CardMatchLog.PANEL_SIZE
	return l


## 上から 相手の帯(2段)/ 直前の手 / 相手の砂丘 / 手番の板 / 自分の砂丘 / 自分の帯 / 手札 / メニュー。
static func _make_portrait() -> CardMatchLayout:
	var l := CardMatchLayout.new()
	l.portrait = true
	l.screen_size = Vector2(ScreenOrientation.PORTRAIT_SIZE)
	l.pose_path = "res://resources/sand_poses/match_portrait.tres"
	l.rail_rect = Rect2(0, 496, 720, 104)
	l.flip_mark_rect = Rect2(0, 496, 250, 104)
	l.coin_rect = Rect2(258, 510, 96, 72)
	l.prompt_rect = Rect2(250, 500, 204, 92)
	l.clock_rect = Rect2(356, 496, 80, 104)
	l.turn_end_rect = Rect2(458, 496, 262, 104)
	l.table_rect = Rect2(10, 230, 700, 636)
	l.reveal_center = Vector2(360, 372)
	l.foe_pitch = 116.8
	l.own_pitch = 116.8
	l.foe_foot = Vector2(68, 392)
	l.own_foot = Vector2(68, 794)
	l.piece_scale = PORTRAIT_PIECE_SCALE
	l.stat_scale = PORTRAIT_STAT_SCALE
	l.stat_spread = PORTRAIT_STAT_SPREAD
	l.label_scale = PORTRAIT_LABEL_SCALE
	l.flip_button_size = Vector2(104, 44)
	l.flip_button_font = 24
	# 指で押す高さの下限(72px)まで、面の外へ広げる。
	l.flip_button_reach = Vector2(4, 14)
	l.hand_fan = true
	l.hand_area = Rect2(10, 964, 700, 230)
	l.hand_top = 968.0
	l.hand_scale = PORTRAIT_HAND_SCALE
	l.hand_select_lift = PORTRAIT_HAND_SELECT_LIFT
	l.detail_scale = PORTRAIT_DETAIL_SCALE
	l.text_scale = PORTRAIT_TEXT_SCALE
	l.history_position = Vector2(26, 180)
	l.history_step = Vector2(232, 0)
	l.history_font = 22
	l.history_small_font = 18
	l.history_tiles = PORTRAIT_HISTORY_TILES
	l.plaque_rect = Rect2(476, 162, 230, 48)
	l.assist_position = Vector2(334, 62)
	l.assist_font = 21
	l.menu_rect = Rect2(566, 1204, 136, 72)
	l.menu_font = 26
	l.version_position = Vector2(26, 1250)
	l.version_font = 18
	l.prompt_font = 26
	l.prompt_small_font = 20
	l.tutorial_scale = PORTRAIT_TUTORIAL_SCALE
	l.tutorial_band_position = PORTRAIT_TUTORIAL_BAND.position
	l.tutorial_band_size = Vector2(
		PORTRAIT_TUTORIAL_BAND.size.x / PORTRAIT_TUTORIAL_SCALE, PORTRAIT_TUTORIAL_BAND.size.y
	)
	l.replay_center = Vector2(482, 546)
	l.replay_columns = 3
	l.replay_scale = 1.4
	# 縦は一群を画面のちょうど中央へ。札は2列に折り返す。
	l.mulligan_top = (l.screen_size.y - CardMatchMulligan.content_height(true)) * 0.5
	l.mulligan_card_gap = 24.0
	l.log_panel_size = Vector2(
		l.screen_size.x - PORTRAIT_SIDE * 4.0, l.screen_size.y - PORTRAIT_SIDE * 10.0
	)
	l.log_scale = PORTRAIT_LOG_SCALE
	return l
