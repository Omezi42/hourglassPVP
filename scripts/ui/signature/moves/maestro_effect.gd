extends SandPlay
## マエストロの効果(GameDesign.md 9章): 反転トリガーが2回目に発動する直前に、頭上の砂の指揮棒が返っ
## た駒へ向けてもう一度振られ、棒の先から砂が走る


func _init() -> void:
	hit = .60
	total = .82
	up = 170.0


func forms() -> Array:
	return [SandForms.bar(0.07), SandShape.of(card)]


func open() -> void:
	var hold := near(0, 74)
	var aim := wrapf((over(0, 0) - hold).angle() + PI * 0.5, -PI, PI)
	var way := side_of(0)
	var baton := actor(92.0, hold, {"shape": forms()[0], "source": from, "pivot": Vector2(0, 0.46)})
	(
		baton
		. form(0.14)
		. at(0.10)
		. turn(-0.7 * way, 0.14, SandActor.OUT)
		. at(0.26)
		. turn(0.5 * way, 0.12, SandActor.SOFT)
		. turn(-0.4 * way, 0.10)
		. turn(aim, 0.10, SandActor.IN)
	)
	baton.at(0.62).crumble(0.20, Vector2.ZERO, 60.0)
	var sign_at := over(0, 10)
	var mark := actor(96.0, sign_at, {"shape": forms()[1], "source": hold})
	mark.at(0.46).form(0.14).at(0.60).grow(1.15, 0.04).grow(1.0, 0.06).at(0.66).crumble(
		0.16, Vector2.ZERO, 40.0
	)
	trace(
		span(hold, sign_at, -24.0),
		0.48,
		0.12,
		110,
		Vector2.ZERO,
		{"area": Vector2(4, 4), "wild": Vector2(30, 30), "fall": 0.1, "life": 0.24}
	)
