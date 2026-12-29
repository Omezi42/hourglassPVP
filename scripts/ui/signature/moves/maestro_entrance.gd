extends SandPlay
## マエストロの登場(GameDesign.md 9章): 登場で、駒の頭上に砂の指揮棒が現れて弧を描き、
## 振り下ろした先から五線の砂が左右に広がって、フォルテの記号が1つ弾んで消える


func _init() -> void:
	hit = .30
	total = 1.05


func sound() -> int:
	return SoundBank.Sfx.SIG_MAESTRO


func forms() -> Array:
	return [SandForms.bar(0.07), SandShape.of(card)]


func open() -> void:
	var hold := near(0, 166)
	var baton := actor(
		88.0, hold, {"shape": forms()[0], "source": near(0, 120), "pivot": Vector2(0, 0.46)}
	)
	(
		baton
		. at(0.24)
		. form(0.14)
		. at(0.32)
		. turn(-0.9, 0.14, SandActor.OUT)
		. turn(0.9, 0.12, SandActor.IN)
		. turn(0.6, 0.10, SandActor.OVER)
		. at(0.78)
		. crumble(0.24, Vector2.ZERO, 80.0)
	)
	for row in 5:
		for way: float in [-1.0, 1.0]:
			var start := near(way * 6.0, 118 - 13 * row)
			line(
				span(start, start + Vector2(way * 128.0, 0) * zoom, -12.0),
				0.56,
				0.16,
				0.18,
				70,
				{"area": Vector2(2, 1), "size": 2.6, "wild": Vector2(4, 4)}
			)
	var mark := actor(84.0, near(0, 92), {"shape": forms()[1]})
	(
		mark
		. grow(0.5, 0.0)
		. at(0.58)
		. form(0.10)
		. meanwhile()
		. grow(1.1, 0.12, SandActor.OUT)
		. grow(1.0, 0.08)
		. at(0.86)
		. crumble(0.19, Vector2.ZERO, 60.0)
	)
