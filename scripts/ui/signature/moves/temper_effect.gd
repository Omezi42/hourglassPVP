extends SandPlay
## テンパーの効果(GameDesign.md 9章): 被弾で、駒の縁が赤く灼けて火の粉が舞い、頭上から砂の雫が落ちて
## 湯気が噴き上がり、湯気の中で明るい波紋が広がる(焼き入れ)


func _init() -> void:
	hit = .64
	total = .96
	up = 170.0


func forms() -> Array:
	return [motif("drip")]


func open() -> void:
	for way: float in [-1.0, 1.0]:
		var edge := span(near(way * 50.0, -76), near(way * 40.0, 78))
		trace(
			edge,
			0.0,
			0.34,
			130,
			Vector2(0, -60),
			{
				"hue": fire(),
				"area": Vector2(7, 7),
				"wild": Vector2(50, 60),
				"fall": -0.12,
				"life": 0.4,
				"size": 3.6
			}
		)
	var drop := actor(
		58.0, near(0, 140), {"shape": forms()[0], "hue": water(), "source": near(0, 190)}
	)
	drop.at(0.12).form(0.20).at(0.34).fly(near(0, 70), 0.12, SandActor.IN).crumble(
		0.08, Vector2.ZERO, 0.0
	)
	puff(
		near(0, 72),
		0.46,
		70,
		Vector2(0, -130),
		{"hue": water(), "area": Vector2(30, 5), "wild": Vector2(330, 160), "life": 0.4}
	)
	for x: float in [-38.0, 0.0, 38.0]:
		jet(
			near(x, 40),
			0.46,
			0.26,
			60,
			Vector2(x * 1.4, -240),
			{
				"hue": [UiPalette.STEAM, UiPalette.SMOKE],
				"area": Vector2(12, 20),
				"wild": Vector2(70, 60),
				"fall": -0.1,
				"size": 4.6,
				"life": 0.5
			}
		)
