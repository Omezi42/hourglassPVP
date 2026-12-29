extends SandPlay
## ダストの効果(GameDesign.md 9章): 余砂で、小山から砂ぼこりが巻き上がって丸い塊になり、
## 回りながら相手の体力の溝へ投げつけられて、当たった所でぱっと砂煙が広がる


func _init() -> void:
	hit = .54
	total = .76


func open() -> void:
	var hold := near(0, 40)
	var ball := actor(76.0, hold, {"source": foot})
	ball.form(0.22).meanwhile().spin(-2.0, 0.24).at(0.24).by(Vector2(0, 16), 0.08, SandActor.OUT)
	ball.at(0.32).fly(targets[0], 0.22, SandActor.IN, 60.0).meanwhile().spin(7.0, 0.22).crumble(
		0.16, Vector2.ZERO, 20.0
	)
	jet(
		foot,
		0.0,
		0.2,
		120,
		Vector2(0, -260),
		{"hue": dust(foot), "area": Vector2(40, 4), "wild": Vector2(120, 120), "fall": 0.4}
	)
	tail(ball, 0.30, 0.24, 130, {"area": Vector2(26, 26), "size": 3.8, "life": 0.36})
	puff(
		targets[0],
		0.54,
		120,
		Vector2(0, -20),
		{
			"hue": dust(foot),
			"area": Vector2(50, 12),
			"wild": Vector2(520, 170),
			"fall": 0.12,
			"size": 4.6,
			"life": 0.6
		}
	)
