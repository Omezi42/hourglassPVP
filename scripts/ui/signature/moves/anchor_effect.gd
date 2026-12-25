extends SandPlay
## アンカーの効果(GameDesign.md 9章): 落砂で、砂の錨が鎖とともに駒の前へ落ちて砂に食い込み、
## そこから波が砂の面を伝って味方の駒それぞれへ届き、明るい波紋が広がる


func _init() -> void:
	hit = .60
	total = .92
	up = 204.0


func sound() -> int:
	return SoundBank.Sfx.SIG_ANCHOR


func open() -> void:
	arrive_in_turn(0.50)
	var bite := foot + Vector2(0, -26) * zoom
	var anchor := actor(108.0, near(0, 150), {"source": near(0, 190)})
	anchor.form(0.16).at(0.16).fly(bite, 0.14, SandActor.IN).shake(Vector2(0, 6), 1.5, 0.14)
	anchor.at(0.50).by(Vector2(0, 22), 0.36).meanwhile().crumble(0.36, Vector2.ZERO, 30.0)
	line(
		span(near(0, 200), bite + Vector2(0, -50) * zoom),
		0.10,
		0.20,
		0.30,
		80,
		{"area": Vector2(3, 3), "size": 3.8}
	)
	puff(
		foot,
		0.30,
		90,
		Vector2(0, -230),
		{
			"hue": dust(foot),
			"area": Vector2(30, 4),
			"wild": Vector2(380, 150),
			"floor": foot.y + 6.0,
			"size": 4.0,
			"life": 0.5
		}
	)
	ripple(foot, 150.0, 0.30)
	for i in targets.size():
		var swell := {
			"hue": dust(foot) + colors,
			"area": Vector2(14, 5),
			"wild": Vector2(50, 80),
			"life": 0.28,
			"size": 3.6
		}
		trace(span(foot, base(i)), 0.32, arrival(i) - 0.32, 60, Vector2(0, -80), swell)
