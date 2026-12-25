extends SandPlay
## スプラウトの効果(GameDesign.md 9章): 余砂で、小山から砂の若芽が伸びて葉を開き、
## 片方の葉が離れて札に変わり、自分の山札へひらりと飛んでいく


func _init() -> void:
	hit = .74
	total = .96


func forms() -> Array:
	return [SandForms.half(card, -1.0), SandForms.half(card, 1.0), SandForms.slip()]


func open() -> void:
	var root := {"pivot": Vector2(-0.06, 0.4), "source": foot}
	var stem := actor(108.0, foot, root.merged({"shape": forms()[0]}))
	var leaf := actor(108.0, foot, root.merged({"shape": forms()[1]}))
	for each: SandActor in [stem, leaf]:
		each.size(Vector2(0.4, 0.05), 0.0).form(0.12).meanwhile().size(
			Vector2(0.7, 1.12), 0.18, SandActor.OUT
		)
		each.size(Vector2.ONE, 0.12, SandActor.OVER)
	stem.at(0.62).crumble(0.26, Vector2.ZERO, 40.0)
	leaf.at(0.36).turn(0.3, 0.10).meanwhile().by(Vector2(10, -34), 0.12, SandActor.OUT).crumble(
		0.12, Vector2.ZERO, 0.0
	)
	puff(
		foot,
		0.02,
		40,
		Vector2(0, -150),
		{"hue": dust(foot), "floor": foot.y + 4.0, "area": Vector2(22, 4)}
	)
	deal(near(44, 34), 0.50, 0.24)
