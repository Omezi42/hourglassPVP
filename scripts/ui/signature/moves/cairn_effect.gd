extends SandPlay
## ケルンの効果(GameDesign.md 9章): 設置で、駒の足元に平たい石が3つ順に落ちて積み上がり、
## 最後の石が載ったところで明るい波紋が広がる


func _init() -> void:
	hit = .51
	total = .83


func forms() -> Array:
	return [SandForms.slab()]


func open() -> void:
	var way := 1.0
	var foot_at := foot + Vector2(way * 76.0, 0) * zoom
	for i in 3:
		var seat := foot_at + Vector2([0, 5, -3][i], -12 - 22 * i) * zoom
		var stone := actor(
			92.0 - 18.0 * i,
			seat + Vector2(0, -96) * zoom,
			{"shape": forms()[0], "source": from, "turn": [0.5, -0.6, 0.4][i]}
		)
		var land_at := 0.23 + 0.14 * i
		(
			stone
			. at(land_at - 0.23)
			. form(0.12)
			. at(land_at - 0.12)
			. fly(seat, 0.12, SandActor.IN)
			. meanwhile()
			. turn([0.04, -0.06, 0.08][i], 0.12)
		)
		stone.shake(Vector2(0, 3), 1.0, 0.08).at(0.62).crumble(0.21, Vector2.ZERO, 40.0)
		puff(
			seat,
			land_at,
			22,
			Vector2(0, -90),
			{
				"hue": dust(foot),
				"area": Vector2(30, 4),
				"wild": Vector2(180, 60),
				"floor": foot.y + 5.0
			}
		)
