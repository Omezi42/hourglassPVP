extends SandPlay
## チェイサーの登場(GameDesign.md 9章): 登場で、砂の狼の頭が炎の尾を引いて駒の左から右へ駆け抜け、
## 噛み合わせるように縮んで、足元に火の筋が残って消える


func _init() -> void:
	hit = .30
	total = .88


func sound() -> int:
	return SoundBank.Sfx.SIG_CHASER


func open() -> void:
	var wolf := actor(112.0, near(-250, 46), {"source": near(-290, 40), "flip": true})
	(
		wolf
		. form(0.10)
		. at(0.06)
		. fly(near(-20, 60), 0.22, SandActor.IN, 16.0)
		. fly(near(210, 46), 0.22, SandActor.OUT, 10.0)
		. size(Vector2(1.2, 0.7), 0.05, SandActor.IN)
		. size(Vector2.ONE, 0.07, SandActor.OVER)
		. crumble(0.18, Vector2(80, 0), 40.0)
	)
	tail(
		wolf,
		0.06,
		0.44,
		280,
		{
			"hue": fire(),
			"area": Vector2(20, 26),
			"wild": Vector2(60, 50),
			"fall": -0.05,
			"size": 3.8,
			"life": 0.36
		}
	)
	for i in 3:
		trace(
			span(near(-150, 6 - 7 * i), near(170, 6 - 7 * i)),
			0.24 + 0.03 * i,
			0.26,
			110,
			Vector2(0, -50),
			{
				"hue": fire(),
				"area": Vector2(8, 3),
				"wild": Vector2(40, 40),
				"fall": 0.0,
				"life": 0.4
			}
		)
