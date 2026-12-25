extends "res://tools/tests/press_smoke.gd"
## 本物の選ぶ画面(対局の種類・ソロモード)の板を1枚ずつ押し込み、器ごと沈む・外へずらすとやめる・
## 離すと1回だけ進む・砂に触れている板だけが砂を盛り上げることを確かめる。

const LEFT := Vector2(0.25, 0.5)
const RIGHT := Vector2(0.75, 0.5)
## 上は器と隣の板の間、下は砂。
const OUTSIDE := Vector2(0.5, -0.6)
const BLINK := 0.004

var _choice: ChoiceScreen
var _started := 0


func _check() -> void:
	for kind: ChoiceScreen.Kind in [ChoiceScreen.Kind.BATTLE, ChoiceScreen.Kind.SOLO]:
		_choice = ChoiceScreen.new(kind)
		_stage.add_child(_choice)
		_choice.visible = true
		_choice.open()
		_choice.settle()
		await process_frame
		for i in _choice._planks.size():
			await _check_plank(_choice._planks[i], _choice._rects()[i])
		await _check_two_at_once()
		await _check_after_leaving()
		_choice.queue_free()
		await process_frame


func _check_plank(plank: ChoicePlank, box: Rect2) -> void:
	var what := plank.label
	_started = 0
	var count := func() -> void: _started += 1
	plank.pressed.connect(count)
	_button(box, LEFT, true)
	await _until(func() -> bool: return plank._sink.share() > NEARLY, what + "が、押しても沈まない")
	_expect(plank.rotation < 0.0, what + "の左を押しても、左が深く沈まない")
	var on_sand := box.end.y + plank._sink.deep > SandLand.front_of("choice", -1).top_at(box.end.x)
	_expect((_pushed(plank) > 0.0) == on_sand, what + "の、砂の盛り上がりが違う")
	_move(box, RIGHT)
	await _until(func() -> bool: return plank.rotation > 0.0, what + "の傾きが指に付いてこない")
	_move(box, OUTSIDE)
	await _until(
		func() -> bool: return plank._sink.share() < 1.0 - NEARLY, what + "が、外へずらしても浮き上がらない"
	)
	_button(box, OUTSIDE, false)
	await _until(_is_flat.bind(plank, box), what + "をやめた後、平らに戻らない")
	_expect(_started == 0, what + "の外で離したのに進む")
	_button(box, LEFT, true)
	await process_frame
	_button(box, LEFT, false)
	_expect(_started == 1, "%sを短く押して離しても、1回だけ進まない(%d回)" % [what, _started])
	await _until(_is_flat.bind(plank, box), what + "を離した後、平らに戻らない")
	_expect(_pushed(plank) == 0.0, what + "を離した後、砂が盛り上がったまま")
	for vessel in plank._vessels:
		var stands := vessel._vessel.position.y == 0.0 and vessel._vessel.rotation == 0.0
		_expect(stands, what + "の器が、元の姿に戻らない")
	plank.pressed.disconnect(count)


## 1枚目が戻りきる前に2枚目を押しても、両方の砂が盛り上がり、最後は平らになる。
func _check_two_at_once() -> void:
	if _portrait:
		return
	var planks := _choice._planks
	var boxes := _choice._rects()
	_button(boxes[0], LEFT, true)
	await _until(func() -> bool: return planks[0]._sink.share() > NEARLY, "1枚目が沈まない")
	_button(boxes[0], LEFT, false)
	_button(boxes[1], LEFT, true)
	# コマの長さで結果が変わらないよう、短く決まった時間だけ進める。
	for i in 2:
		planks[i]._process(BLINK)
	_expect(_pushed(planks[0]) > 0.0 and _pushed(planks[1]) > 0.0, "2枚の砂が、同時に盛り上がらない")
	_button(boxes[1], LEFT, false)
	for i in 2:
		await _until(_is_flat.bind(planks[i], boxes[i]), "続けて押した後、平らに戻らない")
		_expect(_pushed(planks[i]) == 0.0, "続けて押した後、砂が盛り上がったまま")


## 盛り上がったまま地形が別の画面へ移っても、戻って別の板を押したときに、前の盛り上がりは出ない。
func _check_after_leaving() -> void:
	if _portrait:
		return
	var planks := _choice._planks
	var boxes := _choice._rects()
	_button(boxes[0], LEFT, true)
	await _until(func() -> bool: return planks[0]._sink.share() > NEARLY, "移る前の板が沈まない")
	SandLand.settle("home")
	_button(boxes[0], LEFT, false)
	await _until(_is_flat.bind(planks[0], boxes[0]), "移った後、平らに戻らない")
	SandLand.settle("choice")
	_button(boxes[1], LEFT, true)
	planks[1]._process(BLINK)
	var drifts: PackedVector3Array = SandLand.scene()._layers[-1].values["drift"]
	var heaps := 0
	for drift in drifts:
		heaps += int(drift.y > 0.0)
	var own := SandLand.front_of("choice", -1).drifts.size()
	_expect(heaps == own + PlankSand.HEAPS.size(), "戻った後、前の板の砂が盛り上がる(%d)" % (heaps - own))
	_button(boxes[1], LEFT, false)
	await _until(_is_flat.bind(planks[1], boxes[1]), "戻った後に押した板が、平らに戻らない")


func _pushed(plank: ChoicePlank) -> float:
	var heap: Vector2 = plank.sand._heaps.get(plank, Vector2.ZERO)
	return heap.y
