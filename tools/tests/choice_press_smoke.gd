extends "res://tools/tests/press_smoke.gd"
## 本物の選ぶ画面(対局の種類・ソロモード)の板を1枚ずつ押し込み、器ごと沈む・外へずらすとやめる・
## 離すと1回だけ進む・砂に触れている板だけが砂を盛り上げることを確かめる。

const BLINK := 0.004

var _choice: ChoiceScreen


func _check() -> void:
	for kind: ChoiceScreen.Kind in [ChoiceScreen.Kind.BATTLE, ChoiceScreen.Kind.SOLO]:
		_choice = ChoiceScreen.new(kind)
		_stage.add_child(_choice)
		_choice.visible = true
		_choice.open()
		_choice.settle()
		await process_frame
		for i in _choice._planks.size():
			await _check_one(_choice._planks[i], _choice._rects()[i])
		await _check_two_at_once()
		await _check_after_leaving()
		_choice.queue_free()
		await process_frame


func _check_one(plank: ChoicePlank, box: Rect2) -> void:
	var top := SandLand.front_of("choice", -1).top_at(box.get_center().x)
	await _check_plank(plank, box, box.end.y + plank._sink.deep > top)
	for vessel in plank._vessels:
		var stands := vessel._vessel.position.y == 0.0 and vessel._vessel.rotation == 0.0
		_expect(stands, plank.label + "の器が、元の姿に戻らない")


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
