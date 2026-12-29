extends SandPlay
## ペブルの効果(GameDesign.md 9章): 設置で、駒の足元から平たい小石が1つ弾き出され、
## 水切りのように砂の上を2度跳ねて空いたくぼみで止まり、そこにモートが現れる


func _init() -> void:
	hit = .50
	total = .82


func forms() -> Array:
	return [SandForms.slab()]


func open() -> void:
	var goal := base(0)
	var stone := actor(44.0, foot, {"shape": forms()[0], "source": from})
	var hops: Array[float] = [0.0, 0.42, 0.76, 1.0]
	var lifts: Array[float] = [62.0, 34.0, 14.0]
	stone.form(0.10).at(0.10)
	for i in 3:
		stone.fly(
			foot.lerp(goal, hops[i + 1]), 0.18 - 0.03 * i - 0.02 * (i / 2), SandActor.EVEN, lifts[i]
		)
		ripple(foot.lerp(goal, hops[i + 1]), 50.0 + 18.0 * i, stone.now())
		puff(
			foot.lerp(goal, hops[i + 1]),
			stone.now(),
			26,
			Vector2(side_of(0) * 90.0, -170),
			{"hue": dust(foot), "floor": goal.y + 5.0, "life": 0.4}
		)
	stone.at(0.10).spin(side_of(0) * 9.0, 0.38).at(0.50).crumble(0.16, Vector2.ZERO, 10.0)
	tail(stone, 0.10, 0.38, 70, {"size": 2.6})
