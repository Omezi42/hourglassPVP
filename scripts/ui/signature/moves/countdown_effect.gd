extends SandPlay
## カウントダウンの効果(GameDesign.md 9章): 余砂で、小山の上に砂の丸爆弾が据わり、
## 3度ふくらんで数えるように脈打ってから大きく爆ぜ、砂の輪が盤面へ広がって、届いた駒から順に砕ける


func _init() -> void:
	hit = .72
	total = .94


func open() -> void:
	arrive_in_turn(0.50, true)
	var core := near(0, -10)
	var bomb := actor(108.0, core, {"source": foot})
	bomb.form(0.12)
	for i in 3:
		bomb.at(0.12 + 0.10 * i).grow(1.10 + 0.05 * i, 0.03, SandActor.OUT).grow(1.0, 0.06)
		puff(
			near(46, 34),
			0.12 + 0.10 * i,
			18,
			Vector2(30, -80),
			{
				"hue": [Color.WHITE, UiPalette.FUSE_SPARK],
				"wild": Vector2(140, 120),
				"size": 3.0,
				"life": 0.2
			}
		)
	bomb.at(0.42).grow(1.7, 0.04, SandActor.OUT).meanwhile().crumble(0.12, Vector2.ZERO, 0.0)
	puff(
		core,
		0.42,
		220,
		Vector2(0, -80),
		{
			"hue": fire() + [UiPalette.POWDER_SOOT],
			"wild": Vector2(1000, 760),
			"size": 4.6,
			"life": 0.55
		}
	)
	ripple(foot, 230.0, 0.42)
	for arm in 3:
		trace(
			spiral(foot, TAU * arm / 3.0, 1.5, reach() * 1.05),
			0.43,
			0.32,
			260,
			Vector2(0, -110),
			{
				"hue": fire() + dust(foot),
				"area": Vector2(12, 6),
				"wild": Vector2(50, 60),
				"size": 4.2,
				"life": 0.32
			}
		)
