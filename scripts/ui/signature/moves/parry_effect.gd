extends SandPlay
## パリィの効果(GameDesign.md 9章): 被弾で、駒の前に砂の曲刀が2本交差して打ち込みを受け止め、
## 払うように開いた瞬間に砂が散り、くすんだ筋が殴ってきた駒へ走る


func _init() -> void:
	hit = .44
	total = .66


func forms() -> Array:
	return [motif("duelist")]


func open() -> void:
	var guard := near(0, 0)
	for way: float in [-1.0, 1.0]:
		var blade := actor(
			136.0,
			guard + Vector2(way * -42.0, 44) * zoom,
			{
				"shape": forms()[0],
				"source": from,
				"pivot": Vector2(-0.36, 0.34),
				"flip": way < 0.0,
				"turn": way * 0.9
			}
		)
		(
			blade
			. form(0.12)
			. at(0.08)
			. turn(way * 0.0, 0.10, SandActor.OUT)
			. at(0.20)
			. shake(Vector2(4, 0), 3.0, 0.08)
			. at(0.28)
			. turn(way * -1.1, 0.10, SandActor.IN)
		)
		blade.at(0.42).crumble(0.22, Vector2(way * -30.0, 0), 50.0)
	puff(
		guard + Vector2(0, -16) * zoom,
		0.19,
		46,
		Vector2(0, -60),
		{
			"hue": [Color.WHITE, UiPalette.STEEL, colors[0]],
			"wild": Vector2(420, 320),
			"size": 3.0,
			"life": 0.3
		}
	)
	trace(
		span(guard, over(0, 0)),
		0.30,
		0.14,
		150,
		Vector2.ZERO,
		{
			"hue": [colors[2], colors[1]],
			"area": Vector2(6, 6),
			"wild": Vector2(30, 30),
			"fall": 0.1,
			"size": 3.8,
			"life": 0.26
		}
	)
