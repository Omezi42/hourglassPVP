class_name MatchBandPlan
extends RefCounted
## 情報帯1つぶんの座標(Architecture.md 4.7節)。すべて画面の上の位置で、字は左下か右下の角を基準にする。
## 横と縦で部品を拡大せず、字の大きさごと持ち替える(拡大した字はぼけるため)。

## 帯が受け持つ範囲。相手の帯は、攻撃の的になっている間この全面を押せる。
var area := Rect2()
var icon_at := Vector2.ZERO
var icon_radius := 0.0
## 称号と名前。`name_beside` なら称号の右隣へ名前を続ける。
var title_at := Vector2.ZERO
var title_font := 0
var name_at := Vector2.ZERO
var name_font := 0
var name_beside := false
var name_right := 0.0
## HPの数字の左下と大きさ、溝の右端。
var hp_at := Vector2.ZERO
var hp_font := 0
var hp_right := 0.0
## マナの粒の右端と数字の大きさ、粒の列に使える幅。
var mana_at := Vector2.ZERO
var mana_font := 0
var mana_room := 0.0
## 山札・墓地・手札の字の右端。
var piles_at := Vector2.ZERO
var piles_font := 0
## 吹き出しの左端と、名札側の辺の高さ。
var emote_at := Vector2.ZERO


static func foe(portrait: bool) -> MatchBandPlan:
	var plan := MatchBandPlan.new()
	if portrait:
		plan.area = Rect2(0, 0, 720, 122)
		plan._place_name(Vector2(43, 30), 17, Vector2(70, 37), 18, 24, 430)
		plan._place_hp(Vector2(26, 96), 52, 312)
		plan._place_right(Vector2(694, 52), 34, 180, Vector2(694, 100), 20)
		plan.emote_at = Vector2(26, 118)
		return plan
	plan.area = Rect2(0, 0, 1280, 104)
	plan._place_name(Vector2(32, 38), 19, Vector2(62, 27), 13, 21, 440)
	plan._stack_name(Vector2(62, 50))
	plan._place_hp(Vector2(452, 50), 46, 828)
	plan._place_right(Vector2(1224, 48), 24, 190, Vector2(1224, 92), 14)
	plan.emote_at = Vector2(56, 66)
	return plan


static func own(portrait: bool) -> MatchBandPlan:
	var plan := MatchBandPlan.new()
	if portrait:
		plan.area = Rect2(0, 876, 720, 92)
		plan._place_name(Vector2(43, 899), 17, Vector2(70, 906), 18, 24, 430)
		plan._place_hp(Vector2(26, 960), 52, 400)
		plan._place_right(Vector2(694, 918), 38, 200, Vector2(694, 952), 20)
		plan.emote_at = Vector2(26, 880)
		return plan
	plan.area = Rect2(0, 568, 1280, 124)
	plan._place_name(Vector2(32, 602), 19, Vector2(62, 591), 13, 21, 300)
	plan._stack_name(Vector2(62, 614))
	plan._place_hp(Vector2(32, 676), 58, 286)
	plan._place_right(Vector2(1240, 632), 38, 196, Vector2(1240, 662), 16)
	plan.emote_at = Vector2(32, 572)
	return plan


## HPの溝の矩形。数字の幅で左端が動かないよう、いちばん広い2桁の数字と上限の幅を空けておく。
func groove_rect() -> Rect2:
	var font := TextGlyphs.ui_font()
	var digits := font.get_string_size("24", HORIZONTAL_ALIGNMENT_LEFT, -1, hp_font).x
	var cap := font.get_string_size("/24", HORIZONTAL_ALIGNMENT_LEFT, -1, cap_font()).x
	var left := hp_at.x + digits + cap + hp_font * 0.34
	return Rect2(left, hp_at.y - hp_font * 0.42, hp_right - left, hp_font * 0.36)


func cap_font() -> int:
	return int(hp_font * 0.4)


func _place_name(
	icon: Vector2, radius: float, title: Vector2, title_px: int, name_px: int, right: float
) -> void:
	icon_at = icon
	icon_radius = radius
	title_at = title
	title_font = title_px
	name_at = title
	name_font = name_px
	name_beside = true
	name_right = right


## 称号の下の行へ名前を置く(横)。
func _stack_name(at: Vector2) -> void:
	name_at = at
	name_beside = false


func _place_hp(at: Vector2, px: int, right: float) -> void:
	hp_at = at
	hp_font = px
	hp_right = right


func _place_right(mana: Vector2, mana_px: int, room: float, piles: Vector2, piles_px: int) -> void:
	mana_at = mana
	mana_font = mana_px
	mana_room = room
	piles_at = piles
	piles_font = piles_px
