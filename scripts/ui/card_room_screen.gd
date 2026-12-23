class_name CardRoomScreen
extends Control
## ルームマッチの専用画面(GameDesign.md 11章)。部屋を作る・コードで参加する
## の2つと、その待機をここで完結させる。画面は「入口」と「部屋の中」の2つの段を持つ。
##
## `RoomMatch` を持つのはこの画面であり、選ぶ画面(`ChoiceScreen`)は入口だけを持つ。

signal back_pressed
## 使用デッキを選び直す。デッキ一覧(選択モード)を開くのは `Main` の役目。
signal deck_change_requested
## 対戦が成立した。time_limit は部屋の設定(GameDesign.md 5章)で、対局画面まで運ぶ。
signal matched(match_id: String, my_side: int, opponent_uid: String, time_limit: bool)

enum Role { NONE, HOST, GUEST }

const HEADER_SCENE := "res://scenes/screen_header.tscn"
const PANEL_STYLE := "res://resources/theme/content_panel.tres"

const CREATE_RECT := Rect2(24, 136, 604, 400)
const JOIN_RECT := Rect2(652, 136, 604, 400)
const MESSAGE_RECT := Rect2(24, 544, 1232, 32)
const DECK_RECT := Rect2(24, 584, 1232, 112)
const CARD_TITLE_POS := Vector2(32, 24)
const CARD_SUB_POS := Vector2(32, 68)
const TIME_LABEL_POS := Vector2(32, 116)
const TIME_ON_RECT := Rect2(32, 152, 160, 56)
const TIME_OFF_RECT := Rect2(204, 152, 160, 56)
const TIME_NOTE_POS := Vector2(32, 222)
const CREATE_BUTTON_RECT := Rect2(152, 300, 300, 72)
const ENTRY_TILES_RECT := Rect2(32, 120, 300, 80)
const JOIN_BUTTON_RECT := Rect2(32, 220, 300, 64)
const PAD_POS := Vector2(364, 120)
const PAD_KEY_SIZE := Vector2(64, 54)
const PAD_COLUMNS := 3
const DECK_CAPTION_POS := Vector2(32, 18)
const DECK_NAME_POS := Vector2(32, 44)
const DECK_BUTTON_RECT := Rect2(1000, 26, 200, 60)

const CODE_RECT := Rect2(24, 136, 1232, 128)
const CODE_CAPTION_POS := Vector2(40, 34)
const CODE_HINT_POS := Vector2(40, 68)
const ROOM_TILES_RECT := Rect2(452, 18, 331, 92)
const COPY_BUTTON_RECT := Rect2(832, 34, 150, 60)
const MINE_RECT := Rect2(24, 288, 540, 272)
const FOE_RECT := Rect2(716, 288, 540, 272)
const VS_CENTER := Vector2(640, 424)
const VS_RADIUS := 42.0
const VS_FONT_SIZE := UiPalette.T_TITLE
const TIME_INFO_POS := Vector2(40, 606)
const STATUS_POS := Vector2(40, 640)
const STATUS_WIDTH := 720.0
const LEAVE_RECT := Rect2(772, 612, 220, 72)
const LEAVE_ALONE_RECT := Rect2(1036, 612, 220, 72)
const START_RECT := Rect2(1012, 612, 244, 72)

const TITLE_FONT_SIZE := UiPalette.T_HEAD
const SUB_FONT_SIZE := UiPalette.T_BODY
const BODY_FONT_SIZE := UiPalette.T_LEAD
const NOTE_FONT_SIZE := UiPalette.T_BODY
const DECK_NAME_FONT_SIZE := UiPalette.T_HEAD
const STATUS_FONT_SIZE := UiPalette.T_LEAD

const TIME_ON_NOTE := "1手番につき60秒。手番が移るたびに戻ります"
const TIME_OFF_NOTE := "持ち時間なし。放置した相手を時間切れで倒せなくなります"
## 入口で通信を待つあいだ、押したボタンの文字をこれへ替える(末尾へ巡回ドットが付く)。
const CREATE_PENDING_TEXT := "作成中"
const JOIN_PENDING_TEXT := "参加中"
const CREATE_TEXT := "部屋を作る"
const JOIN_TEXT := "参加する"
const WAIT_FOE_TEXT := "相手の参加を待っています"
const WAIT_FOE_HINT := "コードを入力すると、ここに座ります"
const LOADING_FOE_NAME := "読み込み中"
## 表示名を付けていない相手。自分の名札の既定(`AccountService.display_name_or_default()`)と揃える。
const FOE_FALLBACK_NAME := "ゲスト"
## 「対局を開始」が押せるようになった瞬間に1回だけ膨らむ倍率(尺は `UiPalette.DUR_HOVER` → `DUR_SHOW`)。
const START_PULSE_SCALE := 1.04
const META_FADE_TWEEN := "room_fade_tween"

var _room: RoomMatch
var _role := Role.NONE
var _busy := false
var _in_lobby := false
## ホストが「対局を開始」を押してから成立するまで。デッキも変えられなくする。
var _starting := false
var _code := ""
var _time_limit := true
var _status_base_text := ""
var _status_waiting := false
var _busy_dot_count := 0
var _busy_dots_timer: Timer
## 入口で通信を待っているあいだ、文字を巡回ドット付きの「作成中」「参加中」へ替えているボタン。
var _pending_button: Button
## 入口の1行に添える、ランクマッチで待っている人の数(読めていない・0人は出さない)。
var _ranked_waiting := -1
var _message_text := ""
var _waiting_timer: Timer

var _entrance: Control
var _time_on_button: Button
var _time_off_button: Button
var _time_note: Label
var _create_button: Button
var _join_tiles: CodeTiles
var _join_pad: NumberPad
var _join_button: Button
var _message_label: Label
var _deck_name_label: Label
var _deck_button: Button

var _room_view: Control
var _code_caption: Label
var _code_hint: Label
var _room_tiles: CodeTiles
var _copy_button: Button
var _my_seat: RoomSeat
var _foe_seat: RoomSeat
var _seat_deck_button: Button
var _vs_mark: Control
var _time_info: Label
var _status_label: Label
var _leave_button: Button
var _start_button: Button
var _header: ScreenHeader
## 縦横で置き直す板(`CardRoomArrange`)。
var _create_card: Panel
var _join_card: Panel
var _deck_strip: Panel
var _code_plate: Panel


func _ready() -> void:
	_busy_dots_timer = Timer.new()
	_busy_dots_timer.wait_time = EmptyState.DOTS_INTERVAL
	_busy_dots_timer.timeout.connect(_on_busy_dots_timeout)
	add_child(_busy_dots_timer)
	_waiting_timer = Timer.new()
	_waiting_timer.wait_time = RankedMatchmakingQueue.WAITING_POLL_SECONDS
	_waiting_timer.timeout.connect(_refresh_ranked_waiting)
	add_child(_waiting_timer)
	_waiting_timer.start()
	_build()
	_show_entrance("")


## 画面を開く。待機中に開き直した場合(デッキを選び直して戻ってきた場合)は、
## 進行中の待機を壊さないよう設定の表示だけを描き直す。
func open() -> void:
	_refresh_ranked_waiting()
	_refresh_settings()


## 対局から戻ってきたときに、成立時の状態(ボタンの無効化・部屋のノード)を解く。
func reset_after_match() -> void:
	_discard_session()
	_show_entrance("")


func _build() -> void:
	var backdrop := ScreenBackdrop.new()
	backdrop.room = ScreenBackdrop.Room.HALL
	add_child(backdrop)
	var header: ScreenHeader = load(HEADER_SCENE).instantiate()
	add_child(header)
	_header = header
	header.set_title("ルームマッチ")
	header.back_pressed.connect(_on_back_pressed)
	_entrance = _make_layer()
	_build_create_card()
	_build_join_card()
	_message_label = _make_label(_entrance, "", BODY_FONT_SIZE, UiPalette.IVORY)
	_message_label.position = MESSAGE_RECT.position
	_message_label.size = MESSAGE_RECT.size
	_message_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_build_deck_strip()
	_room_view = _make_layer()
	_build_code_plate()
	_build_seats()
	_build_footer()


## 縦横が変わったときに `Main` から呼ばれる(Architecture.md 4.7節)。待機中の部屋・入力中のコードは保つ。
func apply_orientation(portrait: bool) -> void:
	if _header == null:
		return
	_header.apply_orientation(portrait)
	CardRoomArrange.apply(self, portrait)


func _make_layer() -> Control:
	var layer := Control.new()
	layer.anchor_right = 1.0
	layer.anchor_bottom = 1.0
	layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(layer)
	return layer


func _make_panel(parent: Control, rect: Rect2) -> Panel:
	var panel := Panel.new()
	panel.position = rect.position
	panel.size = rect.size
	var style: StyleBox = load(PANEL_STYLE)
	if style != null:
		panel.add_theme_stylebox_override("panel", style)
	parent.add_child(panel)
	return panel


func _make_label(parent: Control, text: String, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(label)
	return label


func _place_label(
	parent: Control, text: String, at: Vector2, font_size: int, color: Color
) -> Label:
	var label := _make_label(parent, text, font_size, color)
	label.position = at
	return label


## primary: 主要な操作は塗りつぶした真鍮、副次的な操作は凹んだパネル(GameDesign.md 11章)。
func _make_button(parent: Control, text: String, rect: Rect2, primary: bool) -> Button:
	var button: Button
	if primary:
		button = CodedButton.make_in_group(text, rect.size, CodedButton.PRIMARY_ACTION_GROUP)
	else:
		button = CodedButton.make(text, rect.size)
	button.position = rect.position
	parent.add_child(button)
	return button


func _build_create_card() -> void:
	var card := _make_panel(_entrance, CREATE_RECT)
	_create_card = card
	_place_label(card, "部屋を作る", CARD_TITLE_POS, TITLE_FONT_SIZE, UiPalette.IVORY)
	_place_label(card, "コードを発行して、友達を呼びます", CARD_SUB_POS, SUB_FONT_SIZE, UiPalette.MUTED)
	_place_label(card, "持ち時間", TIME_LABEL_POS, BODY_FONT_SIZE, UiPalette.IVORY)
	_time_on_button = _make_button(card, "あり", TIME_ON_RECT, true)
	_time_on_button.pressed.connect(_set_time_limit.bind(true))
	_time_off_button = _make_button(card, "なし", TIME_OFF_RECT, false)
	_time_off_button.pressed.connect(_set_time_limit.bind(false))
	_time_note = _place_label(card, "", TIME_NOTE_POS, NOTE_FONT_SIZE, UiPalette.MUTED)
	_create_button = _make_button(card, CREATE_TEXT, CREATE_BUTTON_RECT, true)
	_create_button.pressed.connect(_on_create_pressed)


func _build_join_card() -> void:
	var card := _make_panel(_entrance, JOIN_RECT)
	_join_card = card
	_place_label(card, "コードで参加する", CARD_TITLE_POS, TITLE_FONT_SIZE, UiPalette.IVORY)
	_place_label(
		card,
		"友達から受け取った%d桁のコードを入力します" % RoomMatch.CODE_LENGTH,
		CARD_SUB_POS,
		SUB_FONT_SIZE,
		UiPalette.MUTED
	)
	_join_tiles = CodeTiles.new()
	_join_tiles.position = ENTRY_TILES_RECT.position
	_join_tiles.size = ENTRY_TILES_RECT.size
	card.add_child(_join_tiles)
	_join_tiles.make_editable("ルームコード")
	_join_tiles.submitted.connect(_on_join_pressed)
	_join_tiles.code_changed.connect(func(_entered: String) -> void: _refresh_entrance_buttons())
	_join_pad = NumberPad.make(_join_tiles, PAD_KEY_SIZE, PAD_COLUMNS)
	_join_pad.position = PAD_POS
	card.add_child(_join_pad)
	_join_button = _make_button(card, JOIN_TEXT, JOIN_BUTTON_RECT, true)
	_join_button.pressed.connect(_on_join_pressed)


func _build_deck_strip() -> void:
	var strip := _make_panel(_entrance, DECK_RECT)
	_deck_strip = strip
	_place_label(strip, "使用デッキ", DECK_CAPTION_POS, NOTE_FONT_SIZE, UiPalette.MUTED)
	_deck_name_label = _place_label(strip, "", DECK_NAME_POS, DECK_NAME_FONT_SIZE, UiPalette.IVORY)
	_deck_button = _make_button(strip, "デッキを変更", DECK_BUTTON_RECT, false)
	_deck_button.pressed.connect(func() -> void: deck_change_requested.emit())


func _build_code_plate() -> void:
	var plate := _make_panel(_room_view, CODE_RECT)
	_code_plate = plate
	_code_caption = _place_label(plate, "", CODE_CAPTION_POS, STATUS_FONT_SIZE, UiPalette.MUTED)
	_code_hint = _place_label(plate, "", CODE_HINT_POS, NOTE_FONT_SIZE, UiPalette.MUTED)
	_room_tiles = CodeTiles.new()
	_room_tiles.position = ROOM_TILES_RECT.position
	_room_tiles.size = ROOM_TILES_RECT.size
	plate.add_child(_room_tiles)
	_copy_button = _make_button(plate, "コピー", COPY_BUTTON_RECT, false)
	_copy_button.pressed.connect(_on_copy_pressed)


func _build_seats() -> void:
	_my_seat = RoomSeat.new()
	_my_seat.position = MINE_RECT.position
	_my_seat.size = MINE_RECT.size
	_room_view.add_child(_my_seat)
	_seat_deck_button = _make_button(_my_seat, "変更", RoomSeat.DECK_BUTTON_RECT, false)
	_seat_deck_button.pressed.connect(func() -> void: deck_change_requested.emit())
	_foe_seat = RoomSeat.new()
	_foe_seat.position = FOE_RECT.position
	_foe_seat.size = FOE_RECT.size
	_room_view.add_child(_foe_seat)
	_vs_mark = Control.new()
	_vs_mark.anchor_right = 1.0
	_vs_mark.anchor_bottom = 1.0
	_vs_mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_vs_mark.draw.connect(_draw_vs)
	_room_view.add_child(_vs_mark)


func _draw_vs() -> void:
	var rid := _vs_mark.get_canvas_item()
	var center := CardRoomArrange.vs_center()
	UiKit.round_face(rid, center, VS_RADIUS)
	_vs_mark.draw_string(
		get_theme_default_font(),
		center + Vector2(-VS_RADIUS, VS_FONT_SIZE * 0.36),
		"VS",
		HORIZONTAL_ALIGNMENT_CENTER,
		VS_RADIUS * 2.0,
		VS_FONT_SIZE,
		UiPalette.GOLD
	)


func _build_footer() -> void:
	_time_info = _place_label(_room_view, "", TIME_INFO_POS, STATUS_FONT_SIZE, UiPalette.MUTED)
	_status_label = _place_label(_room_view, "", STATUS_POS, STATUS_FONT_SIZE, UiPalette.IVORY)
	_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status_label.size = Vector2(STATUS_WIDTH, 0)
	_leave_button = _make_button(_room_view, "", LEAVE_RECT, false)
	_leave_button.pressed.connect(_on_cancel_pressed)
	_start_button = _make_button(_room_view, "対局を開始", START_RECT, true)
	_start_button.pressed.connect(_on_start_pressed)


## 入口の1行。文言が無いときは、ランクマッチで待っている人がいればその数を出す
## (ルームマッチの入口にも、いま遊べる相手がいることを知らせる。GameDesign.md 11章)。
func _set_message(text: String) -> void:
	_message_text = text
	var line := "" if _busy else RankedWaitLine.room_entrance_line(_ranked_waiting)
	_message_label.text = text if not text.is_empty() else line


## ランクマッチで待っている人の数を読む。見えていないとき・通信できないときは数を出さない。
func _refresh_ranked_waiting() -> void:
	if not is_visible_in_tree() or not _entrance.visible:
		return
	if NetSession.client == null or not await NetSession.sign_in():
		_ranked_waiting = -1
	else:
		_ranked_waiting = await RankedMatchmakingQueue.count_waiting(
			NetSession.client, NetSession.auth.uid
		)
	if _entrance.visible:
		_set_message(_message_text)


## 入口へ戻す。message は失敗・キャンセルの文言(無ければ空)。
func _show_entrance(message: String) -> void:
	_role = Role.NONE
	_in_lobby = false
	_starting = false
	_code = ""
	_entrance.visible = true
	_room_view.visible = false
	_set_busy(false)
	_set_message(message)
	_refresh_settings()


## 部屋の中へ切り替える。コードが決まる前(部屋を作成中)は升を空で出す。
func _show_room(role: Role) -> void:
	_role = role
	_entrance.visible = false
	_room_view.visible = true
	_room_tiles.code = _code
	_code_caption.text = "ルームコード"
	_code_hint.text = "友達に伝えてください" if role == Role.HOST else ""
	_copy_button.visible = role == Role.HOST
	_show_my_seat()
	_foe_seat.show_empty(WAIT_FOE_TEXT, WAIT_FOE_HINT)
	_start_button.visible = role == Role.HOST
	_start_button.disabled = true
	var leave_labels := {Role.HOST: "部屋を閉じる", Role.GUEST: "退出する"}
	_leave_button.text = leave_labels.get(role, "キャンセル")
	CardRoomArrange.place_footer(self, ScreenOrientation.is_portrait())
	_leave_button.disabled = false
	_refresh_settings()


func _show_my_seat() -> void:
	_my_seat.show_player(
		"あなた",
		AccountService.display_name_or_default(),
		AccountService.title_id(),
		AccountService.icon_id(),
		_deck_name()
	)


func _deck_name() -> String:
	var decks := CardDeckSave.list_decks()
	if decks.is_empty():
		return "基本(プリセット)"
	return str(decks[clampi(CardDeckSave.selected_index(), 0, decks.size() - 1)]["name"])


## 使用デッキと持ち時間の表示を描き直す。**持ち時間を変えられるのは部屋を作る前だけ**
## (GameDesign.md 5章)。デッキは相手を待っている間も変えられる。
func _refresh_settings() -> void:
	var has_decks := not CardDeckSave.list_decks().is_empty()
	_deck_name_label.text = _deck_name()
	_deck_button.disabled = _busy or not has_decks
	_seat_deck_button.disabled = not has_decks or _starting
	if _my_seat.visible and not _my_seat.empty:
		_my_seat.deck_name = _deck_name()
		_my_seat.queue_redraw()
	var on_group := CodedButton.PRIMARY_ACTION_GROUP if _time_limit else CodedButton.WIDE_GROUP
	var off_group := CodedButton.WIDE_GROUP if _time_limit else CodedButton.PRIMARY_ACTION_GROUP
	CodedButton.apply_styles(_time_on_button, on_group)
	CodedButton.apply_styles(_time_off_button, off_group)
	_time_on_button.disabled = _busy
	_time_off_button.disabled = _busy
	_time_note.text = TIME_ON_NOTE if _time_limit else TIME_OFF_NOTE
	var limit := _room.time_limit if _room != null and _role == Role.GUEST else _time_limit
	_time_info.text = "持ち時間: あり(1手番60秒)" if limit else "持ち時間: なし"


func _set_time_limit(enabled: bool) -> void:
	if _busy:
		return
	_time_limit = enabled
	_refresh_settings()


## コピーはブラウザに拒否されることがあるが、**失敗しても画面には何も出さない**
## (GameDesign.md 11章)。コード自体が大きく出ており、手入力で足りるため。
func _on_copy_pressed() -> void:
	if _code != "":
		TextCopy.copy(_code)


## 入口で通信を待っている間は、入口の操作をまとめて止める。
func _set_busy(busy: bool) -> void:
	_busy = busy
	if not busy:
		_end_pending()
	_join_tiles.set_editable(not busy)
	_join_pad.set_disabled(busy)
	_refresh_entrance_buttons()
	_refresh_settings()


## 入口の2つの主ボタンの押せる・押せないを1か所で決める。
## 「参加する」はコードが4桁そろうまで押せない(真鍮の面が入口に1つだけ残る)。
func _refresh_entrance_buttons() -> void:
	_create_button.disabled = _busy
	_join_button.disabled = _busy or _join_tiles.code.length() != RoomMatch.CODE_LENGTH


## 作る・参加の通信を待つあいだ、押したボタンの中へ「作成中」「参加中」を出す(札の外には出さない)。
func _begin_pending(create: bool) -> void:
	_set_busy(true)
	_pending_button = _create_button if create else _join_button
	_set_message("")
	_set_status(CREATE_PENDING_TEXT if create else JOIN_PENDING_TEXT, true)


func _end_pending() -> void:
	_pending_button = null
	_create_button.text = CREATE_TEXT
	_join_button.text = JOIN_TEXT


## 部屋のノードを片付ける。参照を外すだけだと、待機のたびに子が積み上がる。
func _discard_session() -> void:
	if is_instance_valid(_room):
		_room.queue_free()
	_room = null


## waiting: 通信を待っている状態。末尾へ巡回ドットが付く。
func _set_status(text: String, waiting := false) -> void:
	if not waiting:
		_end_pending()
	_status_base_text = text
	_status_waiting = waiting
	_busy_dot_count = 0
	if waiting:
		_busy_dots_timer.start()
	else:
		_busy_dots_timer.stop()
	_refresh_status_display()


func _refresh_status_display() -> void:
	var dots := ".".repeat(_busy_dot_count) if _status_waiting else ""
	if _pending_button != null and _status_waiting:
		_pending_button.text = _status_base_text + dots
	elif _entrance.visible:
		_set_message(_status_base_text + dots)
	else:
		_status_label.text = _status_base_text + dots


func _on_busy_dots_timeout() -> void:
	_busy_dot_count = (_busy_dot_count % EmptyState.DOTS_MAX) + 1
	_refresh_status_display()


func _sign_in_or_fail() -> bool:
	var ok: bool = await NetSession.sign_in()
	if not ok:
		_fail("通信に失敗しました。もう一度お試しください")
	return ok


func _fail(message: String) -> void:
	_discard_session()
	_set_status("")
	_show_entrance(message)


## 入力欄のコードを取り出す。桁数の合わない入力は空文字にして呼び出し側で弾く
## (4桁しかないため、打ち間違いをそのまま通信させる意味がない)。
func _room_code_input() -> String:
	var code := _join_tiles.code
	return code if code.length() == RoomMatch.CODE_LENGTH else ""


func _new_room() -> RoomMatch:
	_room = RoomMatch.new(NetSession.client, NetSession.auth)
	add_child(_room)
	return _room


func _on_back_pressed() -> void:
	if _busy or _role != Role.NONE:
		_on_cancel_pressed()
	# 画面を出た後まで「キャンセルしました」を残さない。
	_set_message("")
	back_pressed.emit()


func _on_create_pressed() -> void:
	if _busy:
		return
	_begin_pending(true)
	if not await _sign_in_or_fail():
		return
	var room := _new_room()
	room.room_created.connect(_on_room_created)
	room.matched.connect(_on_matched)
	room.room_ready.connect(_on_room_ready)
	room.room_closed.connect(_on_room_closed)
	room.join_failed.connect(_on_join_failed)
	room.create_room(_time_limit)


func _on_join_pressed() -> void:
	if _busy:
		return
	var code := _room_code_input()
	if code == "":
		_set_message("ルームコードは%d桁の数字です" % RoomMatch.CODE_LENGTH)
		return
	_begin_pending(false)
	if not await _sign_in_or_fail():
		return
	_code = code
	var room := _new_room()
	room.matched.connect(_on_matched)
	room.room_ready.connect(_on_room_ready)
	room.room_closed.connect(_on_room_closed)
	room.join_failed.connect(_on_join_failed)
	room.join_room(code)


## **キャンセルは押した瞬間に効かせ、後片付け(通信)の完了は待たない**
## (応答が遅いと「押しても何も起きない」ように見えるため)。
func _on_cancel_pressed() -> void:
	var room := _room
	_room = null
	var was_waiting := _busy or _role != Role.NONE
	_set_status("")
	_show_entrance("キャンセルしました" if was_waiting else "")
	if room != null:
		await room.cancel()
		room.queue_free()


func _on_room_created(code: String) -> void:
	_code = code
	_busy = false
	_set_status("")
	_show_room(Role.HOST)


## 両者が入室した後のロビー。ここではまだ対局画面へ遷移しない。
func _on_room_ready(_match_id: String, opponent_uid: String, is_host: bool) -> void:
	_busy = false
	if not is_host:
		_set_status("")
		_show_room(Role.GUEST)
	_in_lobby = true
	_start_button.disabled = false
	_set_status("相手が入室しました。準備ができたら開始してください" if is_host else "ホストの開始を待っています", not is_host)
	_fade_in(_status_label)
	_fill_foe_seat(opponent_uid)
	_refresh_settings()
	if is_host:
		_pulse_start_button()


## 透明から `UiPalette.DUR_SHOW` で現れる。大きさ・位置は動かさない。
func _fade_in(node: CanvasItem) -> void:
	if node.has_meta(META_FADE_TWEEN):
		var running: Tween = node.get_meta(META_FADE_TWEEN)
		if running != null and running.is_valid():
			running.kill()
	node.modulate.a = 0.0
	var tween := node.create_tween().set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tween.tween_property(node, "modulate:a", 1.0, UiPalette.DUR_SHOW)
	node.set_meta(META_FADE_TWEEN, tween)


## 押せるようになったことを1回だけ知らせる(繰り返さない)。
func _pulse_start_button() -> void:
	_start_button.pivot_offset = _start_button.size * 0.5
	var tween := _start_button.create_tween()
	(
		tween
		. tween_property(
			_start_button, "scale", Vector2.ONE * START_PULSE_SCALE, UiPalette.DUR_HOVER
		)
		. set_ease(Tween.EASE_OUT)
	)
	tween.tween_property(_start_button, "scale", Vector2.ONE, UiPalette.DUR_SHOW).set_ease(
		Tween.EASE_IN_OUT
	)


## 相手の席をプロフィールで埋める。読み終える前に部屋を出ていたら描かない
## (古い応答で次の部屋の席を上書きしないため)。
func _fill_foe_seat(opponent_uid: String) -> void:
	var room := _room
	var was_empty := _foe_seat.empty
	_foe_seat.show_player("相手", LOADING_FOE_NAME, UserProfileLibrary.DEFAULT_TITLE_ID, "", "")
	if was_empty:
		_fade_in(_foe_seat)
	var profile: Dictionary = await AccountService.fetch_profile(NetSession.client, opponent_uid)
	if room != _room or not _in_lobby:
		return
	var name := str(profile.get("display_name", ""))
	_foe_seat.show_player(
		"相手",
		name if name != "" else FOE_FALLBACK_NAME,
		str(profile.get("title_id", UserProfileLibrary.DEFAULT_TITLE_ID)),
		str(profile.get("icon_id", UserProfileLibrary.DEFAULT_ICON_ID)),
		""
	)


func _on_start_pressed() -> void:
	if not _in_lobby or _role != Role.HOST or _room == null:
		return
	_set_starting(true)
	_set_status("対局を開始しています", true)
	if not await _room.start_room():
		_set_starting(false)
		_set_status("開始できませんでした。もう一度お試しください")


func _set_starting(starting: bool) -> void:
	_starting = starting
	_start_button.disabled = starting
	_leave_button.disabled = starting
	_refresh_settings()


func _on_room_closed() -> void:
	_fail("ルームが閉じられました")


func _on_join_failed(reason: String) -> void:
	_fail("参加に失敗しました(%s)" % _join_failure_message(reason))


## バージョン違いで弾いたときの文言。ビルドIDは時刻順に比較できるため、
## どちらが古いかまで示せる(GameDesign.md 11章)。該当しなければ空文字を返す。
func _version_message(reason: String) -> String:
	match reason:
		"version_older":
			return "新しい版が公開されています。再読み込みしてください"
		"version_newer":
			return "相手が古い版です。相手に再読み込みしてもらってください"
		_:
			return ""


func _join_failure_message(reason: String) -> String:
	var version_message := _version_message(reason)
	if version_message != "":
		return version_message
	match reason:
		"not_found":
			return "コードが見つかりません"
		"full":
			return "その部屋は既に埋まっています"
		"race_lost":
			return "ほぼ同時に別の人が参加しました"
		"room_create_failed":
			return "部屋を作成できませんでした"
		_:
			return reason


## 自分のuidがplayer_a/player_bのどちらとも一致しない場合はやり直させる。双方が後手に
## なると互いのデッキを待ち続けて対局が始まらないため(Architecture.md 6.1節)。
func _on_matched(match_id: String, opponent_uid: String) -> void:
	var time_limit: bool = _room != null and _room.time_limit
	var match_doc: Dictionary = await NetSession.client.get_document("matches/%s" % match_id)
	var my_side: int
	if match_doc.get("player_a", "") == NetSession.auth.uid:
		my_side = MatchState.Side.A
	elif match_doc.get("player_b", "") == NetSession.auth.uid:
		my_side = MatchState.Side.B
	else:
		_fail("対戦相手との同期に失敗しました。もう一度お試しください")
		return
	_in_lobby = false
	_set_status("対戦相手が見つかりました!")
	matched.emit(match_id, my_side, opponent_uid, time_limit)
