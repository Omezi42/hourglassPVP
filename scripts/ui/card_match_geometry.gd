class_name CardMatchGeometry
extends RefCounted
## 対局画面の座標にまつわる小さな問い合わせをまとめる。
## `card_match_screen.gd`が1000行の上限に近いため切り出した(Architecture.md 4.0節)。
## `_screen`参照を持つ切り出しという既存の流儀に従う。

## 縦の指で押す高さの下限(GameDesign.md 9章「縦画面」)。
const TOUCH_MIN_HEIGHT := 72.0

var _screen: Control


func _init(screen: Control) -> void:
	_screen = screen


## HPバーの中心。攻撃が相手プレイヤーを狙うときの的。
func hp_bar_center(side: int) -> Vector2:
	var bar: MatchInfoBand = _screen.bar_for(side)
	return bar.get_transform() * bar.hp_bar_rect().get_center()


## 盤面の1枠の中心。実況の吹き出しを出す位置に使う。
func slot_center(side: int, slot: int) -> Vector2:
	if slot < 0:
		return Vector2(_screen.size.x * 0.5, _screen.layout.table_rect.position.y)
	var view: CardView = _screen.view_at(side, slot)
	return view.on_screen(Vector2(view.size.x * 0.5, CardView.FOOT_Y))


## いま出せる手札の矩形。誘導対局が「これを押す」と光らせるのに使う。
func playable_hand_rects() -> Array[Rect2]:
	var found: Array[Rect2] = []
	for view in _screen._hand_views:
		if view.visible and view.enabled:
			found.append(_to_screen(view, Rect2(Vector2.ZERO, view.size)))
	return found


## 駒・手札の札の見た目の矩形(縮尺を通す)。誘導対局が光らせる輪郭に使う。
func view_rect(view: CardView) -> Rect2:
	return _to_screen(view, Rect2(Vector2.ZERO, view.size))


## ターン終了ボタンの矩形。誘導対局が「ここを押す」と光らせるのに使う。
func end_turn_button_rect() -> Rect2:
	return _screen.layout.turn_end_rect


## マナの数字と粒の列(GameDesign.md 18章「数字の光」)。話題が「使ったマナ」の段(出す)でだけ使う。
func mana_badge_rect(side: int) -> Rect2:
	var bar: MatchInfoBand = _screen.bar_for(side)
	return _to_screen(bar, bar.mana_rect())


## 盤面の1体の体力・攻撃力の数字(GameDesign.md 18章「数字の光」)。
## 話題が「駒の体力と攻撃力」の段(読むだけ)でだけ使う。
func unit_stat_rects(side: int, slot: int) -> Array[Rect2]:
	var view: CardView = _screen.view_at(side, slot)
	var r := CardView.STAT_RADIUS * view.stat_scale
	var found: Array[Rect2] = []
	for health: bool in [false, true]:
		found.append(_to_screen(view, _badge_rect(view.stats.at(health), r)))
	return found


## 体力の数字と溝(GameDesign.md 18章「数字の光」)。話題が「相手HP」の段でだけ使う。
func hp_bar_global_rect(side: int) -> Rect2:
	var bar: MatchInfoBand = _screen.bar_for(side)
	return _to_screen(bar, bar.hp_rect())


## 本体を殴る的の矩形(誘導対局の輪)。縦は高さを指の下限まで広げる。
## 反応する範囲は情報帯の全面なので、輪はその内側に収まる。
func hp_target_global_rect(side: int) -> Rect2:
	var rect := hp_bar_global_rect(side)
	if not _screen.layout.portrait:
		return rect
	var more := maxf(TOUCH_MIN_HEIGHT - rect.size.y, 0.0) * 0.5
	return rect.grow_individual(0.0, more, 0.0, more)


## 反転権の残り回数を示す粒(GameDesign.md 18章「数字の光」)。話題が「反転権の残り」の
## 段でだけ使う。
func flip_right_gauge_rect() -> Rect2:
	return _screen._flip_right.dots_rect()


func _badge_rect(center: Vector2, radius: float) -> Rect2:
	return Rect2(center - Vector2.ONE * radius, Vector2.ONE * radius * 2.0)


## 部品のローカル矩形を画面座標へ(縮尺・軸を通す)。
func _to_screen(control: Control, local: Rect2) -> Rect2:
	return Rect2(control.get_transform() * local.position, local.size * control.scale)
