extends SandPlay
## タイムロック(GameDesign.md 9章): 相手の列のまん中に大きな砂の錠前が現れ、掛け金が下りて閉まると、
## 砂の鎖が左右へ走って相手の駒それぞれに巻きつき、くすんだ波紋が縮む


func _init() -> void:
	hit = .60
	total = .82


func forms() -> Array:
	return [
		SandForms.part(card, "body", func(at: Vector2) -> bool: return at.y >= -0.13),
		SandForms.part(card, "bow", func(at: Vector2) -> bool: return at.y < -0.13)
	]


func open() -> void:
	var middle := Vector2.ZERO
	for i in targets.size():
		middle += over(i, -14) / targets.size()
	var steel := hues(UiPalette.STEEL)
	var body := actor(150.0, middle, {"shape": forms()[0], "source": from})
	(
		body
		. form(0.16)
		. at(0.30)
		. size(Vector2(1.06, 0.92), 0.04)
		. size(Vector2.ONE, 0.08)
		. at(0.60)
		. crumble(0.22, Vector2.ZERO, 70.0)
	)
	var bow := actor(150.0, middle, {"shape": forms()[1], "source": from, "hue": steel})
	(
		bow
		. by(Vector2(0, -26), 0.0)
		. form(0.16)
		. at(0.20)
		. by(Vector2(0, 26), 0.10, SandActor.IN)
		. at(0.60)
		. crumble(0.22, Vector2.ZERO, 70.0)
	)
	flow(from, middle, 0.0, 0.18, 110, 20.0, {"spread": Vector2(50, 50)})
	puff(
		middle + Vector2(0, -30) * zoom,
		0.30,
		40,
		Vector2.ZERO,
		{"hue": [Color.WHITE, UiPalette.STEEL], "wild": Vector2(320, 200), "life": 0.26}
	)
	for i in targets.size():
		line(
			span(middle, over(i, -14), 10.0),
			0.32,
			0.12,
			0.26,
			130,
			{"hue": steel, "area": Vector2(3, 3), "size": 3.8}
		)
		line(
			round_path(over(i, -14), Vector2(60, 18), 0.0, 1.5),
			0.42,
			0.16,
			0.20,
			150,
			{"hue": steel, "area": Vector2(3, 3), "size": 3.8}
		)
