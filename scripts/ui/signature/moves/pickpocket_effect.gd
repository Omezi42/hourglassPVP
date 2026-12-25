extends SandPlay
## ピックポケットの効果(GameDesign.md 9章): 余砂で、小山から砂の筋がこっそり相手の山札へ伸び、
## 札を1枚すり取って引き戻し、札は小山の上で一度弾んで自分の手札へ飛ぶ


func _init() -> void:
	hit = .56
	total = .78


func forms() -> Array:
	return [SandShape.of(card), SandForms.slip()]


func open() -> void:
	var target := deck(foe())
	trace(
		span(foot, target, 30.0),
		0.0,
		0.16,
		130,
		Vector2.ZERO,
		{"area": Vector2(5, 5), "wild": Vector2(24, 24), "fall": 0.0, "life": 0.26}
	)
	var slip := actor(66.0, target, {"shape": forms()[1]})
	(
		slip
		. at(0.10)
		. form(0.07)
		. at(0.17)
		. fly(near(0, 0), 0.17, SandActor.SOFT, 30.0)
		. at(0.36)
		. fly(hand(), 0.20, SandActor.SOFT, 60.0)
		. meanwhile()
		. turn(0.4, 0.10)
		. turn(0.0, 0.10)
		. crumble(0.10)
	)
	tail(slip, 0.17, 0.39, 110)
	var purse := actor(74.0, near(0, -34), {"source": foot, "pivot": Vector2(0, 0.4)})
	(
		purse
		. form(0.12)
		. at(0.34)
		. size(Vector2(1.14, 0.84), 0.04)
		. size(Vector2.ONE, 0.07, SandActor.OVER)
		. at(0.52)
		. crumble(0.22, Vector2.ZERO, 60.0)
	)
