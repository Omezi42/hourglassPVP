extends SandPlay
## キャンドルの効果(GameDesign.md 9章): 余砂で、小山の上に灯った砂の燭台のろうそくが溶けて縮み、
## 流れた蝋のしずくが1つ対象へ跳んで落ち、明るい波紋が広がる


func _init() -> void:
	hit = .56
	total = .78


func forms() -> Array:
	return [SandShape.of(card), motif("drip", SandShape.COARSE)]


func open() -> void:
	var wax := hues(UiPalette.WAX)
	var stick := actor(
		104.0, foot + Vector2(0, -4) * zoom, {"source": foot, "hue": wax, "pivot": Vector2(0, 0.48)}
	)
	stick.form(0.14).at(0.12).size(Vector2(1.06, 0.45), 0.34, SandActor.IN).at(0.50).crumble(
		0.26, Vector2.ZERO, 40.0
	)
	jet(
		near(0, 6),
		0.08,
		0.30,
		60,
		Vector2(0, -120),
		{"hue": fire(), "area": Vector2(5, 14), "wild": Vector2(30, 40), "fall": 0.0, "life": 0.26}
	)
	var tip := near(0, -20)
	var drop := actor(24.0, tip, {"shape": forms()[1], "hue": wax})
	(
		drop
		. at(0.22)
		. form(0.06)
		. at(0.28)
		. fly(over(0, 30), 0.28, SandActor.SOFT, 80.0)
		. size(Vector2(1.6, 0.5), 0.05)
		. crumble(0.10, Vector2.ZERO, 90.0)
	)
	tail(drop, 0.28, 0.28, 80, {"hue": wax, "area": Vector2(5, 5)})
