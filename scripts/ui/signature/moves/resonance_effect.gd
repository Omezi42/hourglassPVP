extends SandPlay
## レゾナンスの効果(GameDesign.md 9章): 駒の頭上で砂の音叉が細かく震え、その震えが砂の筋になって対象
## へ伝わり、対象のそばに同じ音叉が響いて震えたところで返る


func _init() -> void:
	hit = .78
	total = 1.0
	up = 150.0


func open() -> void:
	var hang := near(0, 90)
	var fork := actor(96.0, hang, {"source": from})
	fork.form(0.16).at(0.14).shake(Vector2(5, 0), 12.0, 0.48).at(0.66).crumble(
		0.30, Vector2.ZERO, 70.0
	)
	var answer := actor(110.0, over(0, 10), {"source": over(0, 10), "alpha": 0.8})
	answer.at(0.42).form(0.14).at(0.46).shake(Vector2(5, 0), 8.0, 0.32).at(0.78).crumble(
		0.20, Vector2.ZERO, 60.0
	)
	var wavy := func(k: float) -> Vector2:
		return hang.lerp(over(0, 20), k) + Vector2(0, sin(k * TAU * 4.0) * 12.0 * zoom)
	trace(
		wavy,
		0.20,
		0.26,
		150,
		Vector2.ZERO,
		{"area": Vector2(3, 3), "wild": Vector2(14, 14), "fall": 0.0, "life": 0.34}
	)
	for i in 3:
		ring(foot, (80.0 + 30.0 * i) * zoom, 0.16 + 0.12 * i)
		ring(base(0), (80.0 + 30.0 * i) * zoom, 0.46 + 0.10 * i)
