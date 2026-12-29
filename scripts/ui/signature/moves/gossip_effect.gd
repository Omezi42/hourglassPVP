extends SandPlay
## ゴシップの効果(GameDesign.md 9章): 設置で、駒の頭上に砂の扇がぱっと開いて口元を隠すように揺れ、
## ささやきの砂の波が3つ相手の手札へ流れて、手札の上で札の形が浮かぶ


func _init() -> void:
	hit = .56
	total = .78
	up = 100.0


func forms() -> Array:
	return [SandShape.of(card), SandForms.slip()]


func open() -> void:
	var hang := near(0, 78)
	var fan := actor(104.0, hang, {"source": from, "pivot": Vector2(0, 0.34)})
	(
		fan
		. size(Vector2(0.1, 0.9), 0.0)
		. form(0.10)
		. meanwhile()
		. size(Vector2.ONE, 0.16, SandActor.OVER)
		. at(0.18)
		. sway(0.18, 2.5, 0.36)
		. at(0.56)
		. size(Vector2(0.2, 0.9), 0.10, SandActor.IN)
		. meanwhile()
		. crumble(0.18, Vector2.ZERO, 70.0)
	)
	var goal := hand(foe())
	for i in 3:
		var bend := 22.0 if i % 2 == 0 else -22.0
		var wave := func(k: float) -> Vector2:
			return hang.lerp(goal, k) + Vector2(sin(k * TAU * 1.5) * bend, 0) * zoom
		trace(
			wave,
			0.16 + 0.08 * i,
			0.24,
			80,
			Vector2.ZERO,
			{"area": Vector2(4, 4), "wild": Vector2(24, 24), "fall": 0.0, "life": 0.28}
		)
	for i in 2:
		var slip := actor(
			58.0, goal + Vector2(-26 + 52 * i, 0) * zoom, {"shape": forms()[1], "source": goal}
		)
		slip.at(0.42 + 0.05 * i).form(0.10).at(0.62).crumble(0.14, Vector2.ZERO, 30.0)
