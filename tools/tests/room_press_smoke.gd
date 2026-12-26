extends "res://tools/tests/press_smoke.gd"
## 本物のルームマッチの入口で、「部屋を作る」「参加する」を押し込む。上に立つ自分の器は板ごと沈み、
## 部屋へ入って席へ滑るときは板から離れる。

const CODE := "4829"
const VESSEL_NEAR := 0.6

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
	_room._room.free()
	_room._room = null
