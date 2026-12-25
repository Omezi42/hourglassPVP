extends SandPlay
## ティックの効果(GameDesign.md 9章): 反転で、駒の頭上に砂の天秤が現れて左右に一度かしぎ、
## 下がった皿から砂の玉が弾き飛ばされて相手の体力の溝へ当たる


func _init() -> void:
	hit = .56
	total = .78
	up = 160.0


func forms() -> Array:
	return [SandShape.of(card), SandForms.disc()]


func open() -> void:
	var way := side_of(0)
	var hang := near(0, 92)
	var scales := actor(112.0, hang, {"source": from})
	scales.form(0.18).at(0.14).turn(way * -0.34, 0.12).turn(way * 0.42, 0.10, SandActor.IN).turn(
		0.0, 0.20, SandActor.OVER
	)
	scales.at(0.52).crumble(0.26, Vector2.ZERO, 70.0)
	var dish := hang + Vector2(way * -44.0, 26) * zoom
	var ball := actor(24.0, dish, {"shape": forms()[1], "source": from})
	(
		ball
		. at(0.08)
		. form(0.10)
		. at(0.14)
		. by(Vector2(0, 14), 0.12)
		. fly(targets[0], 0.26, SandActor.EVEN, 40.0)
		. crumble(0.08)
	)
	ball.at(0.30)
	tail(ball, 0.28, 0.24, 80)
	puff(dish, 0.28, 24, Vector2(0, -140))
