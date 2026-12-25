extends "res://tools/tests/press_smoke.gd"
## 本物のリーサルパズルの画面で、「挑戦する」「今日の1問」「エンドレス」を1枚ずつ押し込む。


func _check() -> void:
	var picker := CardPuzzlePickerScreen.new()
	_stage.add_child(picker)
	picker.visible = true
	picker.open()
	picker.settle()
	await process_frame
	# 縦の「挑戦する」は小さい板の上の段で、砂に届かない。
	await _check_plank(picker._go, _box(picker._go), not _portrait)
	for slab: SinkSlab in [picker._daily_slab, picker._endless_slab]:
		if slab.visible:
			await _check_plank(slab, _box(slab), true)
	picker.queue_free()
	await process_frame


static func _box(slab: SinkSlab) -> Rect2:
	return Rect2(slab.position, slab.size)
