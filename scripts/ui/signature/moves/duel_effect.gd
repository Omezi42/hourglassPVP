extends SandPlay
## 果たし合い(GameDesign.md 9章): 離した位置に指をさす砂の手が現れて相手の駒へ突きつけられ、
## 駒の前で砂の刀が左右から振り下ろされて打ち合い、砂がはじける


func _init() -> void:
	hit = .46
	total = .68


func forms() -> Array:
	return [SandShape.of(card), motif("duelist")]


func open() -> void:
	var way := side_of(0)
	var point := actor(104.0, from, {"flip": way > 0.0})
	(
		point
		. form(0.12)
		. at(0.10)
		. by(Vector2(-way * 14.0, 0), 0.05)
		. by(Vector2(way * 34.0, 0), 0.07, SandActor.IN)
		. at(0.32)
		. crumble(0.22, Vector2.ZERO, 60.0)
	)
	trace(
		span(from + Vector2(way * 60.0, 0) * zoom, over(0, 0)),
		0.22,
		0.12,
		80,
		Vector2.ZERO,
		{"area": Vector2(4, 4), "wild": Vector2(30, 30), "life": 0.2}
	)
	for i in targets.size():
		for side: float in [-1.0, 1.0]:
			var blade := actor(
				96.0,
				over(i, -48, side * 54.0),
				{
					"shape": forms()[1],
					"source": over(i, 0),
					"flip": side > 0.0,
					"pivot": Vector2(-0.42, 0.44),
					"hue": hues(UiPalette.STEEL),
					"turn": side * 0.7
				}
			)
			(
				blade
				. at(0.18)
				. form(0.12)
				. meanwhile()
				. turn(side * 1.4, 0.16, SandActor.OUT)
				. at(0.36)
				. turn(-side * 0.35, 0.10, SandActor.IN)
				. shake(Vector2(4, 0), 3.0, 0.06)
				. at(0.52)
				. crumble(0.14, Vector2(side * 40.0, 0), 60.0)
			)
