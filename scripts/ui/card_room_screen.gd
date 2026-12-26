class_name CardRoomScreen
extends SandScreen
## ルームマッチの専用画面(GameDesign.md 11章)。部屋を作る・コードで参加する
## の2つと、その待機をここで完結させる。「入口」(`RoomEntrance`)と「部屋の中」(`RoomLobby`)の2つの段を持つ。
##
## `RoomMatch` を持つのはこの画面であり、選ぶ画面(`ChoiceScreen`)は入口だけを持つ。
## 自分の器は入口から席へ、席から対局の前の場面へと、同じ1つが動いていく。

signal back_pressed
## 使用デッキを選び直す。デッキ一覧(選択モード)を開くのは `Main` の役目。
signal deck_change_requested
## 対戦が成立した。time_limit は部屋の設定(GameDesign.md 5章)で、対局画面まで運ぶ。
signal matched(match_id: String, my_side: int, opponent_uid: String, time_limit: bool)

enum Step { ENTRANCE, CREATING, JOINING, SEATED, STARTING, FOUND }

const TITLE := "ルームマッチ"
const ENTRANCE_POSE := "room"
const HOST_POSE := "room_seats"
## 通信を待つあいだ、押した板の字をこれへ替える(末尾へ巡回する点が付く)。
const CREATE_PENDING := "作成中"
const JOIN_PENDING := "参加中"
const OFFLINE := "通信に失敗しました。もう一度お試しください"
const CLOSED := "ルームが閉じられました"
const UNSYNCED := "対戦相手との同期に失敗しました。もう一度お試しください"
const NOT_STARTED := "開始できませんでした。もう一度お試しください"
const JOIN_FAILURES := {
	"not_found": "コードが見つかりません",
	"full": "その部屋は既に埋まっています",
	"race_lost": "ほぼ同時に別の人が参加しました",
	"room_create_failed": "部屋を作成できませんでした",
	"version_older": "新しい版が公開されています。再読み込みしてください",
	"version_newer": "相手が古い版です。相手に再読み込みしてもらってください",
}
const PRESET_DECK := "基本(プリセット)"
const LOADING_NAME := "読み込み中"
## 表示名を付けていない相手。自分の名札の既定(`AccountService.display_name_or_default()`)と揃える。
const NAMELESS := "ゲスト"
const DOTS := 3
const DOTS_SECONDS := 0.45

const BACK_AT := Vector2(56.0, 60.0)
const BACK_PX := 34
const PORTRAIT_BACK_AT := Vector2(30.0, 80.0)
const PORTRAIT_BACK_PX := 44
## 入口で、「部屋を作る」の板の上に立つ自分の器(x・足元・高さ)。
const VESSEL := Vector3(506.0, 351.0, 230.0)
const PORTRAIT_VESSEL := Vector3(590.0, 351.0, 220.0)

var _room: RoomMatch
var _step := Step.ENTRANCE
var _time_limit := true
var _dots := 0
var _entrance := RoomEntrance.new()
var _lobby := RoomLobby.new()
var _vessel := WaitingVessel.new()
var _back := SandWord.make_back(TITLE)
var _dots_timer := Timer.new()
var _crowd_timer := Timer.new()


func _init() -> void:
	super(ENTRANCE_POSE)
	visible = false
	for part: Control in [_entrance.planks, _lobby.planks, _vessel, _lobby.foe_vessel]:
		middle.add_child(part)
	for part: Control in [_entrance, _lobby, _back]:
		face.add_child(part)
	_entrance.sink_into(_add_sand(ENTRANCE_POSE))
	_lobby.sink_into(_add_sand(HOST_POSE))
	_dots_timer.wait_time = DOTS_SECONDS
	_dots_timer.timeout.connect(_on_dots)
	_crowd_timer.wait_time = RankedMatchmakingQueue.WAITING_POLL_SECONDS
	_crowd_timer.timeout.connect(_refresh_crowd)
	add_child(_dots_timer)
	add_child(_crowd_timer)


## 姿 `pose` の地形で、板から払った砂。
func _add_sand(pose: String) -> PlankSand:
	var sand := PlankSand.new(pose)
	_view.over_sand().add_child(sand)
	return sand


func _ready() -> void:
	_entrance.create_pressed.connect(_on_create_pressed)
	_entrance.join_pressed.connect(_on_join_pressed)
	_entrance.deck_pressed.connect(deck_change_requested.emit)
	_entrance.time_limit_picked.connect(_on_time_limit_picked)
	_lobby.start_pressed.connect(_on_start_pressed)
	_lobby.leave_pressed.connect(_leave_room)
	_lobby.deck_pressed.connect(deck_change_requested.emit)
	# コピーはブラウザに拒否されることがあるが、失敗しても何も出さない(コードは大きく出ている)。
	_lobby.copy_pressed.connect(func() -> void: TextCopy.copy(_lobby.code))
	_back.pressed.connect(_on_back_pressed)
	EscClose.attach(self, _on_back_pressed)
	_crowd_timer.start()
	_show_entrance(true)
	apply_orientation(ScreenOrientation.is_portrait())


## 画面を開く。待機中に開き直した場合(デッキを選び直して戻ってきた場合)は、
## 進行中の待機を壊さないよう表示だけを描き直す。
func open() -> void:
	_refresh_crowd()
	_refresh()


## 対局から戻ってきたときに、成立時の状態(部屋のノード・席)を解く。
func reset_after_match() -> void:
	_discard_room()
	_show_entrance(true)


func _compose() -> void:
	if not is_node_ready():
		return
	_back.place(
		PORTRAIT_BACK_AT if portrait else BACK_AT, PORTRAIT_BACK_PX if portrait else BACK_PX
	)
	for part: RoomPart in [_entrance, _lobby]:
		part.compose(portrait)
	_ride()
	_refresh()
	_stand()


## 自分の器を、いまの段の板に乗せる(参加した側の席に板は無い)。
func _ride() -> void:
	if _seated() and _lobby.is_host:
		_lobby.carry(_vessel, MeetingPlate.Seat.OWN)
	else:
		_vessel.ride(_entrance.create_slab, (PORTRAIT_VESSEL if portrait else VESSEL).x)


## 器を、いまの段の場所へ動かさずに置く。
func _stand() -> void:
	var spot := MeetingSpot.of(portrait)
	var at := _vessel_at()
	_vessel.stand(Vector2(at.x, at.y), at.z, spot.height)
	_vessel.hold(MeetingSpot.SAND)
	if _step == Step.FOUND:
		_vessel.meet(spot, true)
	_lobby.foe_vessel.visible = _seated() and _lobby.foe != null
	if not _lobby.foe_vessel.visible:
		return
	_lobby.seat_foe(true)
	if _step == Step.FOUND:
		_lobby.foe_vessel.meet(spot, true, MeetingPlate.Seat.FOE)


## 自分の器の足元と高さ。
func _vessel_at() -> Vector3:
	if not _seated():
		return PORTRAIT_VESSEL if portrait else VESSEL
	var foot := _lobby.foot(MeetingPlate.Seat.OWN)
	return Vector3(foot.x, foot.y, _lobby.tall())


func _seated() -> bool:
	return _step >= Step.SEATED


func _refresh() -> void:
	var decks := CardDeckSave.list_decks()
	var deck := PRESET_DECK
	if not decks.is_empty():
		deck = str(decks[clampi(CardDeckSave.selected_index(), 0, decks.size() - 1)]["name"])
	_entrance.time_limit = _time_limit
	_entrance.deck_name = deck
	_entrance.can_change_deck = not decks.is_empty()
	_lobby.can_change_deck = not decks.is_empty()
	_lobby.own.name = AccountService.display_name_or_default()
	_lobby.own.title = UserProfileLibrary.get_title_display(AccountService.title_id())
	_lobby.own.icon_id = AccountService.icon_id()
	_lobby.own.deck = deck
	_lobby.starting = _step == Step.STARTING
	_back.visible = _step != Step.FOUND
	_back.disabled = _step == Step.STARTING
	_entrance.refresh()
	_lobby.refresh()


# --- 段の移り変わり ----------------------------------------------------------


## 入口へ戻す。
func _show_entrance(at_once: bool) -> void:
	_step = Step.ENTRANCE
	_lobby.foe = null
	_lobby.trouble = ""
	_wait_with_dots(false)
	_entrance.pending = ""
	_entrance.appear(at_once)
	_lobby.leave(at_once)
	_change_stage(ENTRANCE_POSE, at_once)
	_refresh()


## 部屋へ入る。部屋を作った側は板の上、参加した側は対局の前の場面と同じ砂の上に立つ。
func _enter_lobby(is_host: bool, code: String) -> void:
	_step = Step.SEATED
	_lobby.is_host = is_host
	_lobby.code = code
	_lobby.time_limit = _room.time_limit
	_entrance.pending = ""
	_entrance.create_trouble = ""
	_entrance.join_trouble = ""
	_entrance.leave(not is_visible_in_tree())
	_lobby.appear(not is_visible_in_tree())
	_change_stage(HOST_POSE if is_host else MeetingSpot.POSE, false)
	_refresh()
	_wait_with_dots(true)


## 地形と自分の器を、いまの段の場所へ動かす。見えていないときは、次に出すときの姿だけを替える。
func _change_stage(pose: String, at_once: bool) -> void:
	_pose_name = pose
	if not is_node_ready():
		return
	_ride()
	if at_once or not is_visible_in_tree():
		_stand()
		return
	SandLand.travel(pose, 0)
	var at := _vessel_at()
	_vessel.slide(Vector2(at.x, at.y), at.z, false)
	if _lobby.foe == null and _lobby.foe_vessel.visible:
		var going := create_tween()
		going.tween_property(_lobby.foe_vessel, "modulate:a", 0.0, RoomPart.LEAVE_SECONDS)
		going.tween_callback(_lobby.foe_vessel.hide)


func _wait_with_dots(on: bool) -> void:
	_dots = 0
	if on:
		_dots_timer.start()
	else:
		_dots_timer.stop()


func _on_dots() -> void:
	_dots = _dots % DOTS + 1
	match _step:
		Step.CREATING, Step.JOINING:
			_show_pending()
		Step.SEATED, Step.STARTING:
			_lobby.tick(_dots)


func _show_pending() -> void:
	_entrance.pending_create = _step == Step.CREATING
	var text := CREATE_PENDING if _entrance.pending_create else JOIN_PENDING
	_entrance.pending = text + ".".repeat(_dots)
	_entrance.refresh()


# --- 入口 ----------------------------------------------------------------


## ランクマッチで待っている人の数を読む(ルームマッチの入口にも、いま遊べる相手がいることを知らせる)。
## 見えていないとき・通信できないときは出さない。
func _refresh_crowd() -> void:
	if not is_visible_in_tree() or _step != Step.ENTRANCE:
		return
	var others := -1
	if NetSession.client != null and await NetSession.sign_in():
		others = await RankedMatchmakingQueue.count_waiting(NetSession.client, NetSession.auth.uid)
	_entrance.crowd = RankedWaitLine.room_entrance_line(others)
	if _step == Step.ENTRANCE:
		_entrance.refresh()


func _on_time_limit_picked(enabled: bool) -> void:
	_time_limit = enabled
	_refresh()


func _on_create_pressed() -> void:
	if await _begin(Step.CREATING):
		_room.room_created.connect(_on_room_created)
		_room.create_room(_time_limit)


func _on_join_pressed() -> void:
	var code := _entrance.tiles.code
	if code.length() == RoomMatch.CODE_LENGTH and await _begin(Step.JOINING):
		_room.join_room(code)


## 押した板の字を替えて、通信できるようにする。待つあいだに画面を離れていたら進めない。
func _begin(step: Step) -> bool:
	if _step != Step.ENTRANCE:
		return false
	_step = step
	_entrance.create_trouble = ""
	_entrance.join_trouble = ""
	_wait_with_dots(true)
	_show_pending()
	var signed_in: bool = await NetSession.sign_in()
	if _step != step:
		return false
	if not signed_in:
		_fail(OFFLINE)
		return false
	_room = RoomMatch.new(NetSession.client, NetSession.auth)
	add_child(_room)
	_room.matched.connect(_on_matched)
	_room.room_ready.connect(_on_room_ready)
	_room.room_closed.connect(_fail.bind(CLOSED))
	_room.join_failed.connect(_on_join_failed)
	return true


func _on_join_failed(reason: String) -> void:
	_fail(JOIN_FAILURES.get(reason, reason))


## 入口へ戻して、わけを出す。作ろうとして失敗したときは「作る」の側、ほかは「入る」の側へ。
func _fail(message: String) -> void:
	var creating := _step == Step.CREATING
	_discard_room()
	_entrance.create_trouble = message if creating else ""
	_entrance.join_trouble = "" if creating else message
	_show_entrance(not _seated())


## 部屋のノードを片付ける。参照を外すだけだと、待機のたびに子が積み上がる。
func _discard_room() -> void:
	if is_instance_valid(_room):
		_room.queue_free()
	_room = null


# --- 部屋の中 --------------------------------------------------------------


func _on_room_created(code: String) -> void:
	_enter_lobby(true, code)


## 両者が席に着いた。ここではまだ対局画面へ遷移しない。
func _on_room_ready(_match_id: String, opponent_uid: String, is_host: bool) -> void:
	_lobby.foe = MeetingPlate.Player.new()
	_lobby.foe.name = LOADING_NAME
	if is_host:
		_lobby.seat_foe(not is_visible_in_tree())
	else:
		_enter_lobby(false, _entrance.tiles.code)
		_lobby.seat_foe(true)
	_refresh()
	_name_foe(opponent_uid)


## 相手の席をプロフィールで埋める。読み終える前に部屋を出ていたら描かない
## (古い応答で次の部屋の席を上書きしないため)。
func _name_foe(opponent_uid: String) -> void:
	var foe := _lobby.foe
	var profile: Dictionary = await AccountService.fetch_profile(NetSession.client, opponent_uid)
	if foe != _lobby.foe:
		return
	var name := str(profile.get("display_name", ""))
	foe.name = name if name != "" else NAMELESS
	foe.title = UserProfileLibrary.get_title_display(
		str(profile.get("title_id", UserProfileLibrary.DEFAULT_TITLE_ID))
	)
	foe.icon_id = str(profile.get("icon_id", UserProfileLibrary.DEFAULT_ICON_ID))
	_refresh()


func _on_start_pressed() -> void:
	if _step != Step.SEATED or _room == null:
		return
	_step = Step.STARTING
	_lobby.trouble = ""
	_refresh()
	if not await _room.start_room() and _step == Step.STARTING:
		_step = Step.SEATED
		_lobby.trouble = NOT_STARTED
		_refresh()


## **押した瞬間に効かせ、後片付け(通信)の完了は待たない**
## (応答が遅いと「押しても何も起きない」ように見えるため)。
func _leave_room() -> void:
	var room := _room
	_room = null
	_show_entrance(not _seated())
	if room != null:
		await room.cancel()
		room.queue_free()


## 部屋の中と通信を待つあいだは入口へ、入口からは前の画面へ。
func _on_back_pressed() -> void:
	match _step:
		Step.ENTRANCE:
			_entrance.create_trouble = ""
			_entrance.join_trouble = ""
			back_pressed.emit()
		Step.CREATING, Step.JOINING, Step.SEATED:
			_leave_room()


## 自分のuidがplayer_a/player_bのどちらとも一致しない場合はやり直させる。双方が後手に
## なると互いのデッキを待ち続けて対局が始まらないため(Architecture.md 6.1節)。
func _on_matched(match_id: String, opponent_uid: String) -> void:
	var time_limit: bool = _room != null and _room.time_limit
	var match_doc: Dictionary = await NetSession.client.get_document("matches/%s" % match_id)
	var sides := {
		match_doc.get("player_a", ""): MatchState.Side.A,
		match_doc.get("player_b", ""): MatchState.Side.B,
	}
	if not sides.has(NetSession.auth.uid):
		_fail(UNSYNCED)
		return
	if is_visible_in_tree():
		_gather()
		await get_tree().create_timer(WaitingVessel.SLIDE_SECONDS).timeout
	matched.emit(match_id, sides[NetSession.auth.uid], opponent_uid, time_limit)


## 板が砂へ沈み、2つの器が対局の前の場面の場所へ寄る。
func _gather() -> void:
	_step = Step.FOUND
	_wait_with_dots(false)
	_back.hide()
	var spot := MeetingSpot.of(portrait)
	_lobby.leave()
	_vessel.meet(spot, false)
	_lobby.foe_vessel.meet(spot, false, MeetingPlate.Seat.FOE)
	_pose_name = MeetingSpot.POSE
	SandLand.travel(_pose_name, 0)
	SoundBank.play(SoundBank.Sfx.MATCH_START)
