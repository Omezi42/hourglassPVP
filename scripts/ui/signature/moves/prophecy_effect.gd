extends SandPlay
## 予言(GameDesign.md 9章): 離した位置に砂の札の扇が開き、まん中の1枚が抜け出して太陽の面へ返り、
## 一息に空いたくぼみへ降りて明るい波紋が広がる


func _init() -> void:
	hit = .64
	total = .86


func forms() -> Array:
	return [SandShape.of(card), SandForms.slip(), motif("glow", SandShape.COARSE)]


func open() -> void:
	for i in 5:
		var leaf := actor(
			104.0,
			from + Vector2(0, 40) * zoom,
			{"shape": forms()[1], "source": from, "pivot": Vector2(0, 0.42)}
		)
		leaf.at(0.02).form(0.12).at(0.10).turn((i - 2) * 0.34, 0.16, SandActor.OVER)
		if i != 2:
			leaf.at(0.42).turn(0.0, 0.14, SandActor.IN).at(0.50).crumble(0.22, Vector2.ZERO, 60.0)
			continue
		leaf.at(0.28).by(Vector2(0, -44), 0.12, SandActor.OUT).at(0.42).crumble(
			0.04, Vector2.ZERO, 0.0
		)
	var sun := actor(
		84.0, from + Vector2(0, -46) * zoom, {"shape": forms()[2], "hue": hues(UiPalette.GOLD)}
	)
	(
		sun
		. at(0.36)
		. form(0.06)
		. meanwhile()
		. spin(1.2, 0.28)
		. at(0.44)
		. fly(targets[0], 0.20, SandActor.IN, 50.0)
		. grow(1.4, 0.04)
		. crumble(0.12)
	)
	tail(sun, 0.44, 0.20, 160, {"hue": hues(UiPalette.GOLD), "area": Vector2(16, 16)})
