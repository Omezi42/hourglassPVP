extends RefCounted
## タイトルの裏の下ごしらえ(`Backstage`、Architecture.md 4.0.6節)が、画面に映らないことを確かめる。

var _assert: Callable


func run(assert_true: Callable) -> void:
	_assert = assert_true
	await _test_draws_behind_the_title()


## 後から作った画面はタイトルより手前に並ぶ。描いているあいだだけ奥にいて、済んだら元の並びへ戻る。
func _test_draws_behind_the_title() -> void:
	var stage := Control.new()
	var backstage := Backstage.new()
	var title := Control.new()
	var screen := Control.new()
	var banner := Control.new()
	screen.visible = false
	for part: Node in [backstage, title, screen, banner]:
		stage.add_child(part)
	var tree := Engine.get_main_loop() as SceneTree
	tree.root.add_child(stage)
	var before := stage.get_children()
	var seen: Array[bool] = []
	var watch := func() -> void:
		if screen.visible:
			seen.append(screen.get_index() < title.get_index())
	tree.process_frame.connect(watch)
	await backstage.draw(screen, func(_screen: Control) -> bool: return false)
	tree.process_frame.disconnect(watch)
	_assert.call(not seen.is_empty() and not seen.has(false), "Backstage: draws behind the title")
	_assert.call(stage.get_children() == before, "Backstage: puts the order back")
	_assert.call(not screen.visible, "Backstage: hides the screen again")
	stage.free()
