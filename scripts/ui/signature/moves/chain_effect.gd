extends SandPlay
## チェインの効果(GameDesign.md 9章): 設置で、駒の足元から砂の鎖の輪が一つずつつながって相手の駒へ伸
## び、胴に二重に巻きついて締まり、くすんだ波紋が縮む


func _init() -> void:
	hit = .66
	total = .88


func open() -> void:
	var steel := hues(UiPalette.STEEL)
	var goal := over(0, -20)
	var angle := (goal - from).angle() + PI * 0.25
	for i in 6:
		var spot := (
			from.lerp(goal, (i + 0.7) / 6.5) + Vector2(0, 26.0 * sin((i + 0.5) / 6.0 * PI)) * zoom
		)
		var ring_part := actor(
			46.0, spot, {"source": from.lerp(goal, i / 6.0), "hue": steel, "turn": angle}
		)
		(
			ring_part
			. at(0.04 + 0.055 * i)
			. form(0.07)
			. at(0.50)
			. by(Vector2(0, -26.0 * sin((i + 0.5) / 6.0 * PI)), 0.10, SandActor.IN)
			. at(0.64 + 0.01 * i)
			. crumble(0.18, Vector2.ZERO, 90.0)
		)
	for i in 2:
		line(
			round_path(over(0, 8 - 34 * i), Vector2(62 - 6 * i, 18), PI * i, 1.5),
			0.38 + 0.08 * i,
			0.16,
			0.22,
			170,
			{"hue": steel, "area": Vector2(3, 3), "size": 3.8}
		)
