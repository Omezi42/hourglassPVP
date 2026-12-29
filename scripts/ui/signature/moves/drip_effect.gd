extends SandPlay
## ドリップの効果(GameDesign.md 9章): 落砂で、駒の頭上で砂の雫がふくらんでぽたりと足元へ落ち、
## 跳ねた滴が味方の駒それぞれの頭へ降って、届いた駒から明るい波紋が広がる


func _init() -> void:
	hit = .54
	total = .86
	up = 170.0


func open() -> void:
	arrive_in_turn(0.44)
	var drop := actor(76.0, near(0, 116), {"pivot": Vector2(0, -0.5), "source": near(0, 160)})
	drop.size(Vector2(0.4, 0.2), 0.0).form(0.10).meanwhile().size(
		Vector2(0.9, 1.16), 0.18, SandActor.OUT
	)
	drop.at(0.18).fly(foot - Vector2(0, 60) * zoom, 0.10, SandActor.IN).crumble(
		0.06, Vector2.ZERO, 0.0
	)
	puff(
		foot,
		0.28,
		70,
		Vector2(0, -260),
		{"area": Vector2(20, 4), "wild": Vector2(330, 150), "floor": foot.y + 6.0, "life": 0.5}
	)
	ripple(foot, 120.0, 0.28)
	for i in targets.size():
		var small := actor(34.0, foot, {"shape": motif("drip", SandShape.COARSE), "source": foot})
		(
			small
			. at(0.28)
			. form(0.04)
			. meanwhile()
			. fly(over(i, 40), arrival(i) - 0.28, SandActor.EVEN, 90.0)
			. crumble(0.06, Vector2.ZERO, 0.0)
		)
		tail(small, 0.28, arrival(i) - 0.28, 26)
