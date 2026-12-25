extends SandPlay
## イグニスの効果(GameDesign.md 9章): HPを失うたび、駒の頭上で砂の炎がまん中から翼のように左右へ開
## いて一度羽ばたき、火の筋が駒へ降りて明るい波紋が広がる


func _init() -> void:
	hit = .44
	total = .74
	up = 160.0


func forms() -> Array:
	return [SandForms.half(card, -1.0), SandForms.half(card, 1.0)]


func open() -> void:
	var root := near(0, 58)
	for i in 2:
		var way := -1.0 if i == 0 else 1.0
		var wing := actor(
			104.0,
			root,
			{"shape": forms()[i], "source": from, "hue": fire(), "pivot": Vector2(0, 0.42)}
		)
		(
			wing
			. form(0.10)
			. at(0.08)
			. turn(way * 1.05, 0.12, SandActor.OUT)
			. turn(way * 0.35, 0.10, SandActor.IN)
			. turn(way * 0.9, 0.10, SandActor.OUT)
			. at(0.46)
			. crumble(0.26, Vector2(way * 20.0, 0), -50.0)
		)
		jet(
			root + Vector2(way * 66.0, -40) * zoom,
			0.18,
			0.18,
			50,
			Vector2(way * 40.0, -60),
			{
				"hue": fire(),
				"area": Vector2(16, 16),
				"wild": Vector2(70, 70),
				"fall": 0.0,
				"life": 0.3
			}
		)
	jet(
		root,
		0.28,
		0.14,
		110,
		Vector2(0, 330),
		{
			"hue": fire(),
			"area": Vector2(18, 6),
			"wild": Vector2(40, 70),
			"floor": foot.y + 4.0,
			"size": 3.6,
			"life": 0.42
		}
	)
