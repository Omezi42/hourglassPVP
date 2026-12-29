extends SandPlay
## フラスコの効果(GameDesign.md 9章): 余砂で、小山の上に砂のフラスコが立って薬液が泡立ち、
## 泡が3つ口から抜けて自分の体力の溝へ漂い、順にはじけて明るい波紋が広がる


func _init() -> void:
	hit = .70
	total = 1.02


func forms() -> Array:
	return [SandShape.of(card), SandForms.hoop(0.14)]


func open() -> void:
	var stand := near(0, -10)
	var flask := actor(104.0, stand, {"source": foot})
	flask.form(0.18).at(0.18).shake(Vector2(2, 1), 7.0, 0.26).at(0.56).crumble(
		0.34, Vector2.ZERO, 60.0
	)
	var mouth := near(0, 36)
	for i in 3:
		var leave := 0.18 + 0.09 * i
		var reach := hit - 0.08 * (2 - i)
		var bubble := actor(24.0 + 5.0 * i, mouth, {"shape": forms()[1]})
		bubble.grow(0.3, 0.0).at(leave).form(0.05).meanwhile().grow(1.0, 0.10, SandActor.OVER)
		(
			bubble
			. at(leave)
			. fly(over(0, 0, -22.0 + 22.0 * i), reach - leave, SandActor.SOFT, 56.0 + 12.0 * i)
			. crumble(0.07, Vector2.ZERO, 0.0)
		)
		tail(bubble, leave, reach - leave, 24, {"size": 2.4})
		puff(
			over(0, 0, -22.0 + 22.0 * i),
			reach,
			24,
			Vector2(0, -60),
			{"wild": Vector2(190, 120), "life": 0.32}
		)
	glow_at(0.70, base(0), 96.0)
