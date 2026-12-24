class_name CardMatchMenu
extends RefCounted
## 右下の「メニュー」(GameDesign.md 9章「対局画面の見た目」)。
## ログ・エモート・スキップ(誘導対局)・投了を、ボタンの上へ開く板に縦に並べる。
## 出す・押せるかは対局画面とエモートの進行役が項目そのものへ書き込み、ここは並べ方だけを持つ。

const PADDING := 8.0
const ITEM_GAP := 6.0
const PANEL_GAP := 8.0
const PANEL_ALPHA := 0.94
const ITEM_SIZE := Vector2(148, 38)
const ITEM_FONT := 16
const PORTRAIT_ITEM_SIZE := Vector2(260, 76)
const PORTRAIT_ITEM_FONT := 28
const OPEN_SECONDS := 0.16
const OPEN_SHIFT := 10.0

var log_item: SandSlab
var emote_item: SandSlab
var skip_item: SandSlab
var surrender_item: SandSlab

var _screen: Control
var _button: SandSlab
## パネルの外を押したら閉じるための透明な幕。
var _blocker: Control
var _panel: PaintedPanel
var _tween: Tween
var _item_size := ITEM_SIZE


class PaintedPanel:
	extends Control

	func _draw() -> void:
		var palette := SandPalette.today()
		var face := UiKit.rr(Rect2(Vector2.ZERO, size), SandSlab.CORNER * 2.0)
		UiKit.fill(get_canvas_item(), face, Color(palette.plate_low, PANEL_ALPHA))


func _init(screen: Control) -> void:
	_screen = screen
	_button = SandSlab.make("メニュー", ITEM_SIZE, ITEM_FONT)
	_button.visible = false
	_button.pressed.connect(toggle)
	screen.add_child(_button)
	_blocker = Control.new()
	_blocker.anchor_right = 1.0
	_blocker.anchor_bottom = 1.0
	_blocker.mouse_filter = Control.MOUSE_FILTER_STOP
	_blocker.visible = false
	_blocker.gui_input.connect(_on_blocker_input)
	_panel = PaintedPanel.new()
	_panel.visible = false
	EscClose.attach(_panel, close)
	log_item = _add_item("ログ", func() -> void: screen._log.set_open(true))
	emote_item = _add_item("エモート", func() -> void: screen._emote.toggle_popup())
	skip_item = _add_item("スキップ", func() -> void: screen._tutorial.request_skip())
	surrender_item = _add_item("投了", screen._on_surrender_pressed)
	surrender_item.danger = true


## 開いたパネルは、盤面へ重ねるもののいちばん手前に置く。
func add_panel() -> void:
	_screen.add_child(_blocker)
	_screen.add_child(_panel)


## 押したら閉じる(エモートは選択肢がパネルの脇へ開くため閉じない)。
func _add_item(label: String, action: Callable) -> SandSlab:
	var item := SandSlab.make(label, ITEM_SIZE, ITEM_FONT)
	item.visible = false
	item.pressed.connect(
		func() -> void:
			if item != emote_item:
				close()
			action.call()
	)
	_panel.add_child(item)
	return item


## 向きに合わせて置く(`CardMatchArrange`)。
func apply(layout: CardMatchLayout) -> void:
	close()
	_button.position = layout.menu_rect.position
	_button.custom_minimum_size = layout.menu_rect.size
	_button.size = layout.menu_rect.size
	_button.font_size = layout.menu_font
	_item_size = PORTRAIT_ITEM_SIZE if layout.portrait else ITEM_SIZE
	for item in _items():
		item.font_size = PORTRAIT_ITEM_FONT if layout.portrait else ITEM_FONT
		item.custom_minimum_size = _item_size
		item.size = _item_size
	refresh()


## 対局中だけ出す(マリガンと決着の後は、上に重なる幕や結果の画面が自分の操作を持つ)。
func refresh() -> void:
	var state: MatchState = _screen.state
	var live := state != null and not state.is_match_over() and not state.mulligan_pending
	_button.visible = _screen.interactive and live
	if not _button.visible:
		close()


func hide_all() -> void:
	_button.visible = false
	close()


func toggle() -> void:
	if _panel.visible:
		close()
		return
	# 横では画面の左下に出ている(GameDesign.md 18章)。
	skip_item.visible = _screen._tutorial.visible and _screen.layout.portrait
	_arrange_items()
	_panel.visible = true
	_blocker.visible = true
	_tween = _panel.create_tween().set_parallel(true)
	_tween.set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	_tween.tween_property(_panel, "modulate:a", 1.0, OPEN_SECONDS).from(0.0)
	var home := _panel.position.y
	_tween.tween_property(_panel, "position:y", home, OPEN_SECONDS).from(home + OPEN_SHIFT)


func close() -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_panel.visible = false
	_blocker.visible = false
	if _screen._emote != null:
		_screen._emote.close_popup()


func _items() -> Array[SandSlab]:
	return [log_item, emote_item, skip_item, surrender_item]


## 出す項目だけを詰めて並べる。
func _arrange_items() -> void:
	var y := PADDING
	for item in _items():
		if not item.visible:
			continue
		item.position = Vector2(PADDING, y)
		y += _item_size.y + ITEM_GAP
	_panel.size = Vector2(_item_size.x + PADDING * 2.0, y - ITEM_GAP + PADDING)
	var button := Rect2(_button.position, _button.size)
	_panel.position = Vector2(
		button.end.x - _panel.size.x, button.position.y - PANEL_GAP - _panel.size.y
	)
	_screen._emote.anchor_popup(
		_panel.position + emote_item.position, _panel.position.y + _panel.size.y
	)
	_panel.queue_redraw()


func _on_blocker_input(event: InputEvent) -> void:
	var press := event as InputEventMouseButton
	if press != null and press.pressed:
		close()
