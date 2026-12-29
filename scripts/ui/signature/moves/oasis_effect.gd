extends SandPlay
## オアシスの効果(GameDesign.md 9章): 落砂で、駒の頭上に砂のヤシが伸びて葉を揺らし、
## 根もとに湧いた水の1滴が自分の体力の溝へ山なりに落ちて、明るい波紋が広がる


func _init() -> void:
	hit = .66
	total = 1.0
	up = 156.0


func forms() -> Array:
	return [SandShape.of(card), motif("drip", SandShape.COARSE)]


func open() -> void:
	var root := near(0, 58)
	var palm := actor(104.0, root, {"source": from, "pivot": Vector2(0, 0.42)})
	(
		palm
		. size(Vector2(0.5, 0.1), 0.0)
		. form(0.14)
		. meanwhile()
		. size(Vector2.ONE, 0.20, SandActor.OVER)
		. at(0.22)
		. sway(0.10, 1.5, 0.36)
		. at(0.64)
		. crumble(0.30, Vector2.ZERO, 70.0)
	)
	jet(
		root,
		0.14,
		0.22,
		60,
		Vector2(0, -80),
		{"hue": water(), "area": Vector2(34, 3), "wild": Vector2(80, 40)}
	)
	var drop := actor(30.0, root, {"shape": forms()[1], "hue": water()})
	(
		drop
		. at(0.18)
		. form(0.10)
		. grow(1.3, 0.06)
		. at(0.36)
		. fly(targets[0], 0.30, SandActor.SOFT, 76.0)
		. crumble(0.06)
	)
	tail(drop, 0.36, 0.30, 70, {"hue": water(), "area": Vector2(5, 5)})
	puff(targets[0], 0.66, 40, Vector2(0, -120), {"hue": water(), "wild": Vector2(280, 120)})
