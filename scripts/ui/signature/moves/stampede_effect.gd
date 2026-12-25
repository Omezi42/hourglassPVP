extends SandPlay
## スタンピードの効果(GameDesign.md 9章): 設置で、砂の象が3頭、砂煙を上げて跳ねながら駆け、
## 自分の体力の溝と、手札から出た駒の所へ跳び込む


func _init() -> void:
	hit = .56
	total = .78


func forms() -> Array:
	return [motif("dreameater")]


func open() -> void:
	var goal := base(0)
	var way := side_of(0)
	for i in 3:
		var lane := Vector2(-way * 34.0 * i, -26 - 12 * i) * zoom
		var horse := actor(
			84.0 - 8.0 * i, foot + lane, {"shape": forms()[0], "source": foot, "flip": way < 0.0}
		)
		horse.at(0.03 * i).form(0.10).at(0.10 + 0.03 * i)
		for step in 4:
			horse.fly(
				(foot + lane).lerp(goal + Vector2(0, -20) * zoom, (step + 1) / 4.0),
				0.115 - 0.004 * i,
				SandActor.EVEN,
				26.0
			)
		horse.at(0.12 + 0.03 * i).sway(0.14, 4.0, 0.44).at(0.56 + 0.01 * i).crumble(
			0.16, Vector2(way * 40.0, 0), 60.0
		)
	trace(
		span(foot, goal),
		0.10,
		0.46,
		320,
		Vector2(-way * 60.0, -110),
		{
			"hue": dust(foot),
			"area": Vector2(30, 6),
			"wild": Vector2(150, 90),
			"size": 4.2,
			"life": 0.45
		}
	)
