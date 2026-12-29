extends SandPlay
## ハウンドの効果(GameDesign.md 9章): 駒の足元から砂の犬が飛び出し、砂煙を上げて一直線に駆け、
## 体力がいちばん少ない駒へ跳びかかって噛みつく


func _init() -> void:
	hit = .38
	total = .60


func open() -> void:
	var way := side_of(0)
	var dog := actor(88.0, foot + Vector2(0, -34) * zoom, {"source": foot, "flip": way < 0.0})
	var crouch := foot.lerp(base(0), 0.62) + Vector2(0, -34) * zoom
	dog.form(0.08).at(0.06).fly(crouch, 0.18, SandActor.IN, 18.0).fly(
		over(0, 4), 0.14, SandActor.IN, 44.0
	)
	dog.at(0.24).size(Vector2(1.25, 0.82), 0.10).size(Vector2(0.9, 1.1), 0.05).at(0.40).crumble(
		0.18, Vector2.ZERO, 60.0
	)
	trace(
		span(foot, base(0)),
		0.06,
		0.24,
		130,
		Vector2(0, -120),
		{"hue": dust(foot), "area": Vector2(12, 4), "wild": Vector2(120, 70), "life": 0.36}
	)
	tail(dog, 0.22, 0.16, 60, {"area": Vector2(20, 14)})
