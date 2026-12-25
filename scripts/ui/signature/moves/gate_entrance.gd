extends SandPlay
## ゲートの登場(GameDesign.md 9章): 登場で、駒の左右から砂の門柱がせり上がり、上から横木が落ちて渡っ
## て門の形になり、ひと呼吸おいて砂へ沈む(攻撃できない守護の印)


func _init() -> void:
	hit = .30
	total = 1.02


func sound() -> int:
	return SoundBank.Sfx.SIG_GATE


func forms() -> Array:
	return [
		SandForms.part(card, "posts", func(at: Vector2) -> bool: return at.y > -0.2),
		SandForms.part(card, "beam", func(at: Vector2) -> bool: return at.y <= -0.2)
	]


func open() -> void:
	var foot_at := near(0, -8)
	var posts := actor(196.0, foot_at, {"shape": forms()[0], "pivot": Vector2(0, 0.5)})
	posts.size(Vector2(1.0, 0.05), 0.0).at(0.04).form(0.12).meanwhile().size(
		Vector2.ONE, 0.24, SandActor.OUT
	)
	var beam := actor(
		196.0, near(0, 70), {"shape": forms()[1], "pivot": Vector2(0, 0.5), "source": near(0, 240)}
	)
	beam.at(0.16).form(0.16).at(0.30).fly(foot_at, 0.12, SandActor.IN)
	for each: SandActor in [posts, beam]:
		each.at(0.42).shake(Vector2(0, 5), 1.5, 0.14).at(0.72).by(
			Vector2(0, 40), 0.28, SandActor.IN
		)
		each.meanwhile().crumble(0.28, Vector2.ZERO, 30.0)
	for way: float in [-1.0, 1.0]:
		jet(
			near(way * 58.0, -8),
			0.06,
			0.2,
			50,
			Vector2(way * 60.0, -150),
			{"hue": dust(from), "floor": from.y + 10.0, "area": Vector2(18, 4)}
		)
		puff(near(way * 70.0, 150), 0.42, 24, Vector2(way * 80.0, 40), {"size": 3.6})
	ripple(from, 140.0, 0.42)
