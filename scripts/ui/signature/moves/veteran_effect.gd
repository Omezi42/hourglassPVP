extends SandPlay
## ベテランの効果(GameDesign.md 9章): 戦闘を生き残るたび、駒の頭上から砂の勲章が揺れながら降りて胸に
## 留まり、きらりと光って明るい波紋が広がる


func _init() -> void:
	hit = .40
	total = .62
	up = 110.0


func open() -> void:
	var medal := actor(78.0, near(0, 130), {"source": from, "pivot": Vector2(0, -0.44)})
	(
		medal
		. form(0.12)
		. at(0.08)
		. fly(from + Vector2(0, -34) * zoom, 0.30, SandActor.SOFT)
		. meanwhile()
		. sway(0.4, 1.5, 0.30)
		. at(0.40)
		. grow(1.18, 0.04, SandActor.OUT)
		. grow(1.0, 0.06)
		. at(0.50)
		. crumble(0.12, Vector2.ZERO, 40.0)
	)
	tail(medal, 0.08, 0.30, 60, {"area": Vector2(16, 6)})
	puff(
		from + Vector2(0, 14) * zoom,
		0.40,
		40,
		Vector2.ZERO,
		{"hue": [Color.WHITE, UiPalette.GOLD], "wild": Vector2(320, 260), "life": 0.28, "fall": 0.1}
	)
