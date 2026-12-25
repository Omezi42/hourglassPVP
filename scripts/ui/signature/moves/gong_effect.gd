extends SandPlay
## ゴングの効果(GameDesign.md 9章): 設置で、駒の頭上で砂の太鼓が2度打ち鳴らされ、
## 震えが砂の面を輪になって広がって、駒それぞれへ近い順に届く(味方へは明るい波紋、相手へは砂がはじける)


func _init() -> void:
	hit = .60
	total = .82
	up = 146.0


func open() -> void:
	arrive_in_turn(0.44, true)
	var hang := near(0, 88)
	var drum := actor(100.0, hang, {"source": from, "pivot": Vector2(0, 0.4)})
	drum.at(0.0).by(Vector2(0, 40), 0.0).form(0.14)
	for i in 2:
		var beat := 0.14 + 0.14 * i
		drum.at(beat).size(Vector2(1.16, 0.80), 0.03, SandActor.IN).size(
			Vector2.ONE, 0.09, SandActor.OVER
		)
		puff(
			hang + Vector2(0, -20) * zoom,
			beat,
			34 + 20 * i,
			Vector2(0, -200),
			{"area": Vector2(34, 4), "wild": Vector2(240, 110)}
		)
		trace(
			spiral(foot, PI * i, 2.0, reach() * 1.05),
			beat + 0.02,
			0.32,
			260,
			Vector2(0, -70),
			{
				"hue": dust(foot) + colors,
				"area": Vector2(10, 5),
				"wild": Vector2(40, 40),
				"size": 3.8,
				"life": 0.3
			}
		)
		ripple(foot, 150.0 + 70.0 * i, beat + 0.02)
	drum.at(0.50).crumble(0.30, Vector2.ZERO, 80.0)
