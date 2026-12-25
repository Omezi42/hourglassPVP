extends SandPlay
## トーチの効果(GameDesign.md 9章): 設置で、駒の頭上に砂の松明が掲げられて炎が燃え上がり、
## 火の塊がちぎれて火の粉を引きながら自分の体力の溝へ落ちて炎が立つ


func _init() -> void:
	hit = .56
	total = .78
	up = 150.0


func forms() -> Array:
	return [
		SandForms.part(card, "grip", func(at: Vector2) -> bool: return at.y >= -0.06),
		SandForms.part(card, "flame", func(at: Vector2) -> bool: return at.y < -0.06)
	]


func open() -> void:
	var hang := near(0, 90)
	var grip := actor(108.0, hang, {"shape": forms()[0], "source": from})
	(
		grip
		. form(0.14)
		. at(0.0)
		. by(Vector2(0, 14), 0.0)
		. at(0.08)
		. by(Vector2(0, -14), 0.12, SandActor.OVER)
		. at(0.50)
		. crumble(0.26, Vector2.ZERO, 80.0)
	)
	var tip := hang + Vector2(0, -8) * zoom
	var flame := actor(
		108.0, tip, {"shape": forms()[1], "source": from, "hue": fire(), "pivot": Vector2(0, -0.08)}
	)
	(
		flame
		. at(0.08)
		. size(Vector2(0.4, 0.3), 0.0)
		. form(0.08)
		. meanwhile()
		. size(Vector2(1.15, 1.35), 0.14, SandActor.OUT)
		. size(Vector2.ONE, 0.08)
		. at(0.32)
		. fly(targets[0], 0.24, SandActor.IN, 60.0)
		. crumble(0.06)
	)
	jet(
		tip,
		0.10,
		0.24,
		60,
		Vector2(0, -170),
		{"hue": fire(), "area": Vector2(10, 8), "wild": Vector2(70, 60), "fall": 0.0, "life": 0.3}
	)
	tail(flame, 0.32, 0.24, 150, {"hue": fire(), "area": Vector2(10, 10), "size": 3.6})
	jet(
		targets[0],
		0.56,
		0.12,
		80,
		Vector2(0, -200),
		{"hue": fire(), "area": Vector2(30, 5), "wild": Vector2(120, 80), "fall": 0.0, "life": 0.32}
	)
