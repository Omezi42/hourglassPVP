extends SandPlay
## リブラの効果(GameDesign.md 9章): 設置で、駒の頭上に砂の天秤が現れて大きく傾き、
## ゆっくり水平へ戻るあいだに、下がった皿の砂が山なりに自分の体力の溝へ流れ込んで、明るい波紋が広がる


func _init() -> void:
	hit = .80
	total = 1.10
	up = 150.0


func open() -> void:
	var hang := near(0, 92)
	var way := side_of(0)
	var beam := actor(
		106.0, hang + Vector2(6, -42) * zoom, {"source": from, "pivot": Vector2(0.06, -0.40)}
	)
	(
		beam
		. form(0.18)
		. at(0.12)
		. turn(way * 0.42, 0.18, SandActor.OVER)
		. at(0.40)
		. turn(0.0, 0.40, SandActor.SOFT)
		. at(0.80)
		. crumble(0.28, Vector2.ZERO, 80.0)
	)
	var dish := hang + Vector2(way * 46.0, 30) * zoom
	puff(dish, 0.28, 30, Vector2(0, -60), {"area": Vector2(14, 4), "wild": Vector2(80, 40)})
	flow(
		dish,
		targets[0],
		0.34,
		0.46,
		320,
		60.0,
		{"area": Vector2(14, 5), "spread": Vector2(20, 4), "lag": 0.55, "size": 4.0}
	)
