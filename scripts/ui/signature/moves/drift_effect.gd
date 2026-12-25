extends SandPlay
## ドリフトの効果(GameDesign.md 9章): 余砂で、小山から砂の綿毛が1本ほどけて舞い上がり、
## 左右に揺れながら風に流されて自分の手札へ降りていく


func _init() -> void:
	hit = .80
	total = 1.02


func open() -> void:
	var goal := hand()
	var fluff := actor(74.0, foot, {"source": foot, "pivot": Vector2(0, 0.3)})
	fluff.grow(0.5, 0.0).form(0.18).meanwhile().grow(1.0, 0.2, SandActor.OUT).at(0.04).by(
		Vector2(20, -96), 0.30, SandActor.OUT
	)
	(
		fluff
		. fly(goal, 0.44, SandActor.SOFT, 40.0)
		. at(0.10)
		. sway(0.42, 2.5, 0.66)
		. at(0.42)
		. grow(0.6, 0.36)
		. at(0.76)
		. crumble(0.14, Vector2.ZERO, 0.0)
	)
	tail(
		fluff,
		0.10,
		0.66,
		130,
		{"area": Vector2(22, 12), "wild": Vector2(60, 30), "fall": 0.05, "life": 0.5}
	)
	trace(
		span(foot + Vector2(-50, 0) * zoom, foot + Vector2(60, -70) * zoom, -20.0),
		0.0,
		0.3,
		80,
		Vector2(120, -80),
		{"hue": dust(foot), "wild": Vector2(60, 40), "life": 0.45}
	)
