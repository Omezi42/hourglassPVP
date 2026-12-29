extends SandPlay
## バーストの効果(GameDesign.md 9章): 余砂で、小山が赤く灼けながらふくらんで弾け、
## 砂の破片が相手の駒それぞれへ放射状に飛び散って当たる


func _init() -> void:
	hit = .50
	total = .72


func open() -> void:
	var core := near(0, 0)
	var ball := actor(104.0, core, {"source": foot, "hue": fire()})
	ball.grow(0.3, 0.0).form(0.12).meanwhile().grow(0.8, 0.18, SandActor.OUT).grow(0.7, 0.05).grow(
		1.7, 0.06, SandActor.OUT
	)
	ball.at(0.24).crumble(0.18, Vector2.ZERO, 0.0)
	puff(
		core,
		0.27,
		170,
		Vector2(0, -60),
		{"hue": fire(), "wild": Vector2(900, 700), "size": 4.2, "life": 0.5}
	)
	ripple(foot, 170.0, 0.26)
	for i in targets.size():
		var bit := actor(30.0, core, {"shape": SandShape.of(card, SandShape.COARSE), "hue": fire()})
		(
			bit
			. at(0.26)
			. form(0.03)
			. meanwhile()
			. fly(targets[i], 0.24, SandActor.EVEN, 24.0)
			. meanwhile()
			. spin(9.0, 0.24)
			. crumble(0.06)
		)
		tail(bit, 0.26, 0.24, 60, {"hue": fire(), "size": 3.4})
