extends SandPlay
## ニブルの効果(GameDesign.md 9章): 落砂で、駒の足元から砂のねずみが飛び出して砂煙を上げながら相手の
## 駒へ駆け、跳びついてひとかじりする


func _init() -> void:
	hit = .46
	total = .68


func open() -> void:
	var way := side_of(0)
	var mouse := actor(62.0, foot, {"source": foot, "flip": way < 0.0})
	var goal := over(0, -34)
	mouse.form(0.10).at(0.08)
	for i in 4:
		mouse.fly(foot.lerp(goal, (i + 1) / 5.0), 0.07, SandActor.EVEN, 14.0)
	(
		mouse
		. fly(goal, 0.10, SandActor.IN, 26.0)
		. size(Vector2(1.2, 0.8), 0.04)
		. size(Vector2.ONE, 0.05)
		. crumble(0.12)
	)
	trace(
		span(foot, goal),
		0.08,
		0.30,
		110,
		Vector2(-way * 50.0, -60),
		{"hue": dust(foot), "area": Vector2(10, 4), "wild": Vector2(70, 50), "life": 0.35}
	)
