extends SandPlay
## サンドショット(GameDesign.md 9章): 札の砂粒が寄り集まって弾になり、一度引き絞られてから、
## 砂の尾を引いて相手の体力の溝へ一直線に撃ち込まれ、当たった所で砂がはじける


func _init() -> void:
	hit = .46
	total = .70


func forms() -> Array:
	return [SandForms.disc()]


func open() -> void:
	var aim := (targets[0] - from).normalized()
	var ball := actor(46.0, from, {"shape": forms()[0]})
	(
		ball
		. form(0.20)
		. at(0.0)
		. spin(8.0, 0.46)
		. at(0.18)
		. fly(from - aim * 34.0, 0.12, SandActor.OUT)
		. fly(targets[0], 0.14, SandActor.IN)
		. crumble(0.08)
	)
	ball.at(0.30).size(Vector2(1.0, 1.0), 0.0)
	var draw := {"area": Vector2(6, 6), "spread": Vector2(8, 8), "size": 3.0, "lag": 0.5}
	for i in 6:
		var side := Vector2.from_angle(TAU * i / 6.0) * 90.0
		flow(from + side, from, 0.0, 0.22, 26, 0.0, draw)
	tail(ball, 0.30, 0.16, 170, {"area": Vector2(14, 14), "size": 3.8, "life": 0.36})
	puff(targets[0], 0.46, 70, aim * -160.0, {"wild": Vector2(760, 420), "size": 4.0, "life": 0.55})
