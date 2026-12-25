extends SandPlay
## ウィックの効果(GameDesign.md 9章): 余砂で、小山の上で砂のろうそくの火がふっと消え、
## 立ちのぼった煙の筋が味方の駒それぞれへ低く漂って、届いた駒から明るい波紋が広がる


func _init() -> void:
	hit = .72
	total = 1.04


func forms() -> Array:
	return [
		SandForms.part(card, "wax", func(at: Vector2) -> bool: return at.y >= -0.02),
		SandForms.part(card, "flame", func(at: Vector2) -> bool: return at.y < -0.02)
	]


func open() -> void:
	var stand := foot + Vector2(0, -48) * zoom
	var wax := actor(
		104.0, stand, {"shape": forms()[0], "source": foot, "hue": hues(UiPalette.WAX)}
	)
	wax.form(0.16).at(0.44).crumble(0.36, Vector2.ZERO, 70.0)
	var flame := actor(
		104.0,
		stand,
		{"shape": forms()[1], "source": foot, "hue": fire(), "pivot": Vector2(0, -0.02)}
	)
	(
		flame
		. form(0.14)
		. at(0.12)
		. size(Vector2(0.8, 1.2), 0.06)
		. size(Vector2(1.1, 0.7), 0.06)
		. at(0.24)
		. size(Vector2(0.3, 0.3), 0.08)
		. meanwhile()
		. crumble(0.10, Vector2.ZERO, -60.0)
	)
	var tip := stand + Vector2(0, -14) * zoom
	var smoke := hues(UiPalette.SMOKE)
	jet(
		tip,
		0.24,
		0.24,
		70,
		Vector2(0, -130),
		{"hue": smoke, "area": Vector2(4, 4), "wild": Vector2(30, 30), "fall": -0.1, "life": 0.5}
	)
	for i in targets.size():
		flow(
			tip,
			over(i, 0),
			0.28,
			0.44,
			120,
			46.0,
			{
				"hue": smoke,
				"area": Vector2(6, 6),
				"spread": Vector2(26, 20),
				"lag": 0.5,
				"size": 3.6
			}
		)
