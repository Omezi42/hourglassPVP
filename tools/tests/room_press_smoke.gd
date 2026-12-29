extends "res://tools/tests/press_smoke.gd"
## 本物のルームマッチで、入口の「部屋を作る」「参加する」と、部屋の中の「対局を開始」「部屋を閉じる」を押し込む。
## 上に立つ器は板ごと沈み、部屋へ入ると自分の器が次の板へ乗り換える。

const CODE := "4829"
const VESSEL_NEAR := 0.6
## 相手の器が着いた重みで、板が下がる深さ。
const DIP := 3.0

var _room: CardRoomScreen


func _check() -> void:
	_room = CardRoomScreen.new()
	_stage.add_child(_room)
	_room.visible = true
	_room.apply_orientation(_portrait)
	_room.settle()
	await process_frame
	var part := _room._entrance
	# 押した先の通信は始めない。
	part.create_pressed.disconnect(_room._on_create_pressed)
	part.join_pressed.disconnect(_room._on_join_pressed)
	await _check_vessel(part.create_slab, part._plan.create)
	await _check_plank(part.create_slab, part._plan.create, true)
	await _check_join(part)
	await _check_entering(part)
	await _check_seating(_room._lobby)
	await _check_start(_room._lobby)
	await _check_gathering(part, _room._lobby)
	_room.queue_free()
	await process_frame


func _check_vessel(plank: SinkSlab, rest: Rect2) -> void:
	var glass := _room._vessel._vessel
	var share := (_room._vessel_at().x - rest.position.x) / rest.size.x
	_button(rest, Vector2(share, 0.5), true)
	await _until(func() -> bool: return plank._sink.share() > NEARLY, "器の下を押しても沈まない")
	_expect(glass.position.y > plank._sink.deep * VESSEL_NEAR, "板が沈んでも、器がその場に残る")
	_button(rest, OUTSIDE, false)
	await _until(_is_flat.bind(plank, rest), "器の下を押した後、平らに戻らない")
	_expect(glass.position.y == 0.0 and glass.rotation == 0.0, "器が、元の姿に戻らない")


func _check_join(part: RoomEntrance) -> void:
	_button(part._plan.join, LEFT, true)
	await process_frame
	await process_frame
	_expect(_is_flat(part._join, part._plan.join), "コードがそろう前に「参加する」が沈む")
	_button(part._plan.join, LEFT, false)
	part.tiles.type(CODE)
	await process_frame
	# 縦の「参加する」は砂の上に置いた板で、砂を盛り上げない。
	await _check_plank(part._join, part._plan.join, not _portrait)


## 板が跳ねている途中で部屋へ入っても、器は席へ着き、傾いたまま残らない。
func _check_entering(part: RoomEntrance) -> void:
	_button(part._plan.create, LEFT, true)
	await _until(func() -> bool: return part.create_slab._sink.share() > NEARLY, "入る前の板が沈まない")
	_button(part._plan.create, LEFT, false)
	_room._room = RoomMatch.new(null, null)
	_room._enter_lobby(true, CODE)
	var vessel := _room._vessel
	var seat := _room._vessel_at()
	await _until(
		func() -> bool: return vessel.position.is_equal_approx(Vector2(seat.x, seat.y)), "器が席へ着かない"
	)
	_expect(part.sand.modulate.a == 0.0, "払った砂が、動いた地形の空に残る")
	await _until(
		func() -> bool:
			return (
				is_zero_approx(vessel._vessel.position.y)
				and is_zero_approx(vessel._vessel.rotation)
			),
		"席に着いた器が、傾いたか沈んだまま残る"
	)
	_expect(part.create_slab._sink.riders.is_empty(), "部屋へ入っても、器が入口の板に乗ったまま")


## 相手が席に着くまで「対局を開始」は沈まない。着くと、その重みで少し沈んで戻る。
func _check_seating(lobby: RoomLobby) -> void:
	lobby.start_pressed.disconnect(_room._on_start_pressed)
	lobby.leave_pressed.disconnect(_room._leave_room)
	var rest := lobby._plan.start
	await _until(func() -> bool: return lobby.planks.position.y == 0.0, "部屋の中の板が上がらない")
	_button(rest, LEFT, true)
	await process_frame
	await process_frame
	_expect(_is_flat(lobby._start, rest), "相手が着く前に「対局を開始」が沈む")
	_button(rest, LEFT, false)
	lobby.foe = MeetingPlate.Player.new()
	# 沈んでいるのは0.1秒足らず。早回しのままだと、ほかの検査と重なって1コマが長いときに、沈みがコマの間へ隠れる。
	Engine.time_scale = 1.0
	lobby.seat_foe(false)
	_room._refresh()
	await _until(func() -> bool: return lobby._start._sink.depth() > DIP, "相手の器が着いても、板が沈まない")
	Engine.time_scale = HURRY
	await _until(_is_flat.bind(lobby._start, rest), "相手の器が着いた後、板が平らに戻らない")


func _check_start(lobby: RoomLobby) -> void:
	var rest := lobby._plan.start
	_button(rest, Vector2.ONE * 0.5, true)
	await _until(func() -> bool: return lobby._start._sink.share() > NEARLY, "「対局を開始」が沈まない")
	for vessel: WaitingVessel in [_room._vessel, lobby.foe_vessel]:
		_expect(
			vessel._vessel.position.y > lobby._start._sink.deep * VESSEL_NEAR,
			"「対局を開始」が沈んでも、上の器がその場に残る"
		)
	_button(rest, OUTSIDE, false)
	await _until(_is_flat.bind(lobby._start, rest), "「対局を開始」をやめた後、平らに戻らない")
	await _check_plank(lobby._start, rest, true)
	if not _portrait:
		await _check_plank(lobby._close, lobby._plan.close, true)


## 板が跳ねている途中で対局へ進んでも、2つの器は傾かずに着く。入口へ戻ると、器は入口の板へ乗り直す。
func _check_gathering(part: RoomEntrance, lobby: RoomLobby) -> void:
	_button(lobby._plan.start, LEFT, true)
	await _until(func() -> bool: return lobby._start._sink.share() > NEARLY, "始める前の板が沈まない")
	_button(lobby._plan.start, LEFT, false)
	_room._gather()
	var spot := MeetingSpot.of(_portrait)
	var vessels: Array[WaitingVessel] = [_room._vessel, lobby.foe_vessel]
	for seat in vessels.size():
		var vessel := vessels[seat]
		await _until(
			func() -> bool:
				return (
					vessel.position.is_equal_approx(spot.foot(seat))
					and is_zero_approx(vessel._vessel.position.y)
					and is_zero_approx(vessel._vessel.rotation)
				),
			"対局の前の場面へ寄った器が、傾いたか沈んだまま残る"
		)
	_room.reset_after_match()
	_room.settle()
	await process_frame
	_expect(part.create_slab._sink.riders.size() == 1, "入口へ戻っても、器が板に乗り直さない")
	await _check_vessel(part.create_slab, part._plan.create)
