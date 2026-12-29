extends SandPlay
## シードの効果(GameDesign.md 9章): 余砂で、小山の上に砂の手が現れて種をひとつまみまき、
## 1粒が空いたくぼみへ山なりに落ちて双葉が開き、モートが現れる


func _init() -> void:
	hit = .60
	total = .92


func forms() -> Array:
	return [
		SandForms.part(card, "hand", func(at: Vector2) -> bool: return at.y < -0.12),
		motif("sprout", SandShape.COARSE),
		SandForms.disc()
	]


func open() -> void:
	var way := side_of(0)
	var hand := actor(124.0, near(0, -10), {"shape": forms()[0], "source": foot, "flip": way < 0.0})
	hand.form(0.18).at(0.14).sway(0.16, 2.0, 0.22).at(0.42).crumble(0.30, Vector2.ZERO, 50.0)
	jet(
		near(way * 26.0, 10),
		0.16,
		0.18,
		40,
		Vector2(0, 30),
		{"hue": colors, "area": Vector2(16, 3), "floor": foot.y + 5.0}
	)
	var one := actor(15.0, near(way * 34.0, 10), {"shape": forms()[2]})
	one.at(0.16).form(0.05).at(0.20).fly(base(0), 0.24, SandActor.EVEN, 74.0).crumble(
		0.06, Vector2.ZERO, 0.0
	)
	tail(one, 0.20, 0.24, 40, {"area": Vector2(3, 3), "size": 2.4})
	puff(base(0), 0.44, 24, Vector2(0, -110), {"hue": dust(foot), "floor": base(0).y + 4.0})
	var bud := actor(52.0, base(0), {"shape": forms()[1], "pivot": Vector2(0, 0.45)})
	(
		bud
		. size(Vector2(0.4, 0.05), 0.0)
		. at(0.46)
		. form(0.05)
		. meanwhile()
		. size(Vector2.ONE, 0.14, SandActor.OVER)
		. at(0.66)
		. crumble(0.18, Vector2.ZERO, 20.0)
	)
