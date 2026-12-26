class_name CardMatchActionHistory
extends Control
## 直前の手の列(GameDesign.md 9章)。相手の砂丘の端へ、直近の手を新しい順に直に書く。
## 器が立つ砂の色が誰の手か(明るい砂=自分 / 朱い砂=相手)、小さな器と名前がどのカードかを示す。
## カーソルを乗せるとそのカードの詳細を出す(駒と同じパネル)。
##
## **手は `MatchState` の信号から拾う**。自分の操作・CPU・オンラインの相手のどの経路で
## 適用されても同じ信号が出るため、経路ごとに積む処理を書かずに済む。

const MAX_ITEMS := 4
const ATTACK := "へ攻撃"
## 名前の行の下がり(名前の字の大きさに対する比)。
const NAME_DROP := 1.18
## 器の高さ(1件の高さに対する比)。
const ART_HEIGHT := 0.94
## 器が立つ砂の、足元からの広がり(器の高さに対する比)と、手前の陰の濃さ。
const SAND_HALF := Vector2(0.52, 0.14)
const SAND_SHADE := 0.30
## 新しい1件が左から滑り込む量と時間。古い件は1段ぶん送られる。
const APPEAR_SHIFT := 24.0
const APPEAR_DURATION := 0.22

var _screen: Control
var _font: Font
var _items: Array[Dictionary] = []
var _state: MatchState
var _appear := 1.0
var _appear_tween: Tween
var _hovered: CardData
var _step := Vector2.ZERO
var _name_px := 17
var _verb_px := 13
## 1件の左端から字の左端までと、字に使える幅。
var _indent := 0.0
var _room := 0.0
## 並べる件数(縦は3件)。積むのは常に `MAX_ITEMS` 件。
var _shown := MAX_ITEMS


func _init(screen: Control) -> void:
	_screen = screen
	# 字の上だけでカーソルを受ける(`_has_point`)。何も無い所で奥の砂を塞がないため。
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_exited.connect(_on_mouse_exited)


func _ready() -> void:
	_font = TextGlyphs.ui_font()


## 置き場所と並びの向き(`CardMatchArrange`)。
## `spare` は列の末尾から空ける件数(縦のソロモードで、対局中の札に1件ぶんを譲る)。
func set_layout(layout: CardMatchLayout, spare: int = 0) -> void:
	_step = layout.history_step
	_name_px = layout.history_font
	_verb_px = layout.history_small_font
	_shown = layout.history_tiles - spare
	_indent = layout.history_indent
	_room = layout.history_room
	# 1件目の「自分 設置」の行の頭が `history_position` に来るように置く。
	position = layout.history_position - Vector2(_indent, _verb_px)
	size = _step * (_shown - 1) + _item_size()
	queue_redraw()


func _item_size() -> Vector2:
	return Vector2(_indent + _room, _verb_px + _name_px * (NAME_DROP + 0.3))


## 新しい対局の状態へつなぎ直す。前の対局の状態は解放済みのため切らなくてよい。
func watch(state: MatchState) -> void:
	clear()
	_state = state
	state.unit_played.connect(
		func(side: int, slot: int) -> void: _push(side, "設置", _unit_card(side, slot))
	)
	state.spell_cast.connect(func(side: int, card: CardData) -> void: _push(side, "砂術", card))
	state.unit_flipped.connect(
		func(side: int, slot: int) -> void: _push(side, "反転", _unit_card(side, slot))
	)
	state.flip_right_used.connect(
		func(actor: int, target_side: int, slot: int) -> void:
			_push(actor, "反転権", _unit_card(target_side, slot))
	)
	state.attack_performed.connect(_on_attack)


func clear() -> void:
	_items.clear()
	_hovered = null
	queue_redraw()


func _has_point(point: Vector2) -> bool:
	return _card_at(point) != null


func _card_at(point: Vector2) -> CardData:
	for i in mini(_items.size(), _shown):
		if Rect2(_step * i, _item_size()).has_point(point):
			return _items[i]["card"]
	return null


func _gui_input(event: InputEvent) -> void:
	# タッチには乗せる動きが無いため、押したら読む。
	var pressed := TouchInput.active and ClickArea.is_primary_click(event)
	if not pressed and not event is InputEventMouseMotion:
		return
	var card := _card_at((event as InputEventMouse).position)
	if card == _hovered:
		return
	_hovered = card
	_screen._reader.show_card(card)


func _on_mouse_exited() -> void:
	_hovered = null
	_screen._reader.leave()


func _on_attack(side: int, slot: int, target_slot: int) -> void:
	var target: CardData = null
	if target_slot >= 0:
		target = _unit_card(MatchState.other_side(side), target_slot)
	_push(side, target.display_name if target != null else "本体", _unit_card(side, slot), ATTACK)


func _unit_card(side: int, slot: int) -> CardData:
	var unit: CardInstance = _state.board[side][slot]
	return unit.data if unit != null else null


## `tail` は、幅が足りなくても切らずに残す語。
func _push(side: int, verb: String, card: CardData, tail := "") -> void:
	if card == null:
		return
	_items.push_front({"side": side, "verb": verb, "card": card, "tail": tail})
	# 積み直しで板の中身がずれるため、次にカーソルが動いたとき出し直させる。
	_hovered = null
	if _items.size() > MAX_ITEMS:
		_items.pop_back()
	if _appear_tween != null and _appear_tween.is_valid():
		_appear_tween.kill()
	_appear_tween = create_tween()
	_appear_tween.tween_method(_set_appear, 0.0, 1.0, APPEAR_DURATION).set_ease(Tween.EASE_OUT)


func _set_appear(value: float) -> void:
	_appear = value
	queue_redraw()


func _draw() -> void:
	if _items.is_empty() or _screen.state == null:
		return
	for i in mini(_items.size(), _shown):
		var at := _step * (i - (1.0 - _appear))
		var alpha := 1.0
		if i == 0:
			at = Vector2(-APPEAR_SHIFT * (1.0 - _appear), 0.0)
			alpha = _appear
		_draw_item(at, _items[i], alpha)


func _draw_item(at: Vector2, item: Dictionary, alpha: float) -> void:
	var own: bool = item["side"] == _screen.my_side
	var palette := SandPalette.today()
	var art := _item_size().y * ART_HEIGHT
	var foot := at + Vector2(_indent * 0.5, art)
	_draw_sand(foot, art, palette.sand_hi if own else SandPalette.foe, alpha)
	SandMarks.likeness(self, foot, art, item["card"], Color(1.0, 1.0, 1.0, alpha))
	var left := at.x + _indent
	var verb := "%s %s" % ["自分" if own else "相手", item["verb"]]
	verb = fitted(verb, _verb_px, _room, item["tail"])
	_text(Vector2(left, at.y + _verb_px), verb, _verb_px, Color(palette.soft, alpha))
	var card: CardData = item["card"]
	var base := at.y + _verb_px + _name_px * NAME_DROP
	var shown := fitted(card.display_name, _name_px, _room)
	_text(Vector2(left, base), shown, _name_px, Color(palette.text, alpha))


## 器が立つ砂。手前へ向かって陰る。
func _draw_sand(foot: Vector2, tall: float, sand: Color, alpha: float) -> void:
	var lit := Color(sand, alpha)
	var low := Color(sand.darkened(SAND_SHADE), alpha)
	var patch := UiKit.ellipse(foot, SAND_HALF * tall)
	UiKit.vgrad(get_canvas_item(), patch, [[0.0, lit], [1.0, low]], true)


## 幅を超える文字は `…` で切る(`draw_string` の幅指定は切らずに縮めないため)。
## `tail` は切らずに末尾へ残す(何をした手かが読めなくならないように)。
static func fitted(value: String, font_size: int, max_width: float, tail := "") -> String:
	var font := TextGlyphs.ui_font()
	var shown := value
	while (
		shown.length() > 1
		and (
			font.get_string_size(shown + tail, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
			> max_width
		)
	):
		shown = shown.left(shown.length() - 2) + "…"
	return shown + tail


func _text(pos: Vector2, value: String, font_size: int, color: Color) -> void:
	draw_string(_font, pos, value, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)
