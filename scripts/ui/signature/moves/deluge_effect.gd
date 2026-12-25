extends SandPlay
## デリュージの効果(GameDesign.md 9章): 設置で、自分の列の上に砂の雨雲が左右から湧いて広がり、
## 味方の駒すべてへいっせいに雨が降り注いで、しぶきが跳ねて明るい波紋が広がる


func _init() -> void:
	hit = .50
	total = .72
	up = 110.0


func forms() -> Array:
	return [SandForms.part(card, "cloud", func(at: Vector2) -> bool: return at.y < 0.12)]


func open() -> void:
	var gray := hues(UiPalette.STORM_CLOUD)
	for i in targets.size():
		var way := -1.0 if i % 2 == 0 else 1.0
		var sky := crest(i, 118)
		var cloud := actor(
			150.0,
			sky + Vector2(way * 60.0, 0) * zoom,
			{"shape": forms()[0], "source": sky, "hue": gray, "pivot": Vector2(0, -0.2)}
		)
		(
			cloud
			. at(0.02 * i)
			. form(0.18)
			. meanwhile()
			. fly(sky, 0.24, SandActor.OUT)
			. at(0.24)
			. shake(Vector2(2, 1), 5.0, 0.28)
			. at(0.52)
			. crumble(0.20, Vector2(way * 40.0, 0), -20.0)
		)
		jet(
			Vector2(base(i).x, sky.y + 14.0 * zoom),
			0.22,
			0.30,
			200,
			Vector2(-20, 420),
			{
				"hue": water(),
				"area": Vector2(50, 5),
				"wild": Vector2(16, 90),
				"floor": base(i).y + 4.0,
				"size": 3.4,
				"life": 0.42
			}
		)
		jet(
			base(i),
			0.40,
			0.16,
			60,
			Vector2(0, -130),
			{
				"hue": water(),
				"area": Vector2(46, 4),
				"wild": Vector2(120, 60),
				"floor": base(i).y + 5.0
			}
		)
