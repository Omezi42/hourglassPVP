extends SandPlay
## マリオネットの効果(GameDesign.md 9章): 落砂で、駒の頭上に砂の踊り子の人形が糸で吊られて現れ、
## 2度大きく傾いて踊るたびに赤い砂の糸が相手の駒へ張り、最後に糸が引かれて砂がはじける


func _init() -> void:
	hit = .60
	total = .82
	up = 112.0


func open() -> void:
	var hang := near(0, 72)
	var top := near(0, 150)
	var dancer := actor(112.0, top, {"source": from, "pivot": Vector2(-0.1, -0.48)})
	(
		dancer
		. form(0.14)
		. at(0.12)
		. turn(0.36, 0.12, SandActor.OUT)
		. turn(-0.36, 0.16)
		. turn(0.44, 0.14, SandActor.OVER)
		. turn(0.0, 0.08)
		. at(0.62)
		. crumble(0.20, Vector2.ZERO, 80.0)
	)
	var cord := {"hue": hues(UiPalette.SIGNAL_RED), "area": Vector2(1, 1), "size": 2.8}
	for i in targets.size():
		for beat in 3:
			line(
				span(top, over(i, 20), 46.0 - 23.0 * beat),
				0.18 + 0.14 * beat,
				0.08,
				0.10,
				140,
				cord
			)
		line(round_path(over(i, 10), Vector2(52, 18), 0.0, 1.5), 0.46, 0.12, 0.10, 110, cord)
