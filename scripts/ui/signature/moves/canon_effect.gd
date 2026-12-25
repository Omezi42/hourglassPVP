extends SandPlay
## カノンの効果(GameDesign.md 9章): 反転で、駒の頭上に砂のト音記号がなぞり描かれ、
## 音符が1つ弾んで進み、同じ道をもう1つが遅れて追いかけて、届いた瞬間に対象が返る


func _init() -> void:
	hit = .92
	total = 1.14
	up = 160.0


func forms() -> Array:
	return [SandShape.of(card), motif("chorus", SandShape.COARSE)]


func open() -> void:
	var hang := near(0, 94)
	var clef := actor(112.0, hang, {"source": near(0, 30)})
	clef.form(0.30).at(0.30).sway(0.10, 1.5, 0.36).at(0.72).crumble(0.34, Vector2.ZERO, 80.0)
	var goal := over(0, 20)
	for i in 2:
		var leave := 0.26 + 0.18 * i
		var note := actor(46.0, hang, {"shape": forms()[1], "alpha": 1.0 if i == 1 else 0.75})
		note.at(leave - 0.06).form(0.08).at(leave)
		for step in range(1, 5):
			note.fly(hang.lerp(goal, step / 4.0), 0.12, SandActor.EVEN, 30.0)
		note.crumble(0.10)
		tail(note, leave, 0.48, 70)
