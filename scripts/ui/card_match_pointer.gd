class_name CardMatchPointer
extends RefCounted
## 画面全体で受ける操作(Architecture.md 4.0節)。右クリック・Esc・何もない所を押す取り消しと、Space のターン終了、
## 指の位置の控え。札と駒の操作は `CardMatchGesture` が持つ。
## 切り出した他の進行役と同じく、画面の私設メンバを直に触る。

var _screen: Control


func _init(screen: Control) -> void:
	_screen = screen


## 攻撃の予測で「いま指している相手」を切り替える(GameDesign.md 9章)。
## 相手の駒・相手のHP帯へ入ったときと、そこから出たときに呼ぶ。
func set_hover_target(target: int) -> void:
	var s := _screen
	if s._selection == null or s._selection.hover_target == target:
		return
	s._selection.hover(target)
	s.foe_bar.aimed = target == CardMatchSelection.FACE
	if s.state != null and s._selection.is_board_selection():
		s._targets.refresh_own_preview()


## 右クリックの取り消しは GUI より先(`_input`)で受ける。画面そのものと駒が
## `MOUSE_FILTER_STOP` でマウスを受け止めるため、`_unhandled_input` までは届かない。
func on_input(event: InputEvent) -> void:
	if event is InputEventMouse:
		var local := _screen.make_input_local(event) as InputEventMouse
		_screen._gesture.pointer = local.position
	var click := event as InputEventMouseButton
	if click != null and click.pressed and click.button_index == MOUSE_BUTTON_RIGHT:
		_cancel()
	var key := event as InputEventKey
	if key != null and key.pressed and key.keycode == KEY_SPACE:
		_on_space(key)


## Space = ターン終了(GameDesign.md 9章「操作」)。GUIより先に受けて対局中は必ず使い切る。
## 押したボタンが持つフォーカスへSpaceが届くと、最後に押したボタン(投了など)をもう一度押してしまうため。
func _on_space(key: InputEventKey) -> void:
	var s := _screen
	if not s.is_visible_in_tree() or not s._interactive:
		return
	s.get_viewport().set_input_as_handled()
	if key.echo or _overlay_open():
		return
	var button: Button = s._end_turn_button
	if button.visible and not button.disabled and not s._gesture.holding():
		s._on_end_turn_pressed()


## 盤面の上に重ね物(マリガン・ログ・墓地・メニュー・エモート)が開いているか。
func _overlay_open() -> bool:
	var s := _screen
	return (
		s.mulligan_open()
		or s._log.visible
		or s._pile.is_open()
		or s._menu._panel.visible
		or s._emote.popup_open()
	)


## 盤面の何もない所を押したら取り消す(GameDesign.md 9章)。駒・ボタン・情報帯は押下を
## 受け止めるため、ここへ届くのは卓や隙間を押したときだけ。
func on_gui_input(event: InputEvent) -> void:
	if not ClickArea.is_primary_click(event):
		return
	var at: Vector2 = _screen._gesture.pointer
	if _screen.layout.table_rect.has_point(at):
		_screen._stage.puff(at)
	_cancel()


## Escはモーダル側の「閉じる」を先に通すため、GUI が使わなかったものだけを受ける。
func on_unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		_cancel()


## 選択は右クリックとEscでも取り消せるようにする(GameDesign.md 9章)。
## 「他を押す」以外に戻る手段が無いと、対象選択に入った後の抜け方が分からない。
func _cancel() -> void:
	var s := _screen
	if not s._interactive:
		return
	# エモートの選択も同じ操作で閉じる。開いたまま盤面を隠し続ける状態を作らない。
	if s._emote != null and s._emote.popup_open():
		s._emote.close_popup()
		s.get_viewport().set_input_as_handled()
		return
	if s._gesture.let_go():
		s.refresh()
		s.get_viewport().set_input_as_handled()
		return
	if s._selection.is_empty():
		return
	if s._selection.is_ally_stage():
		s._targets.ally.back()
		return
	cancel_selection()
	s.refresh()
	s.get_viewport().set_input_as_handled()


## 選択を取り消す。光っていた枠を「短く縮んで消える」動きで消してから
## `selection` をクリアする(GameDesign.md 9章「対局画面の手触り」)。**選択の完了
## (出す/攻撃/反転/砂術を撃つ)による解除は対象にしない**——そちらは選んでいた駒が
## 演出そのもので置き換わるため、フッと消える見え方にはならない。
func cancel_selection() -> void:
	var s := _screen
	for view in s._foe_slots:
		if view.selected:
			view.play_unselect()
	for view in s._own_slots:
		if view.selected:
			view.play_unselect()
	s._selection.clear()
	s._forecast.clear()
