extends SandPlay
## チャームの効果(GameDesign.md 9章): 設置で、駒の頭上に砂の心が浮かんで2度脈打ち、
## 赤い砂の糸を引いて相手の駒へ飛び、ふくらんで包み込むと駒が寝返って波紋が回る


func _init() -> void:
	hit = .70
	total = .92
	up = 112.0


func open() -> void:
	var hang := near(0, 84)
	var heart := actor(92.0, hang, {"source": from})
	heart.form(0.16)
	for i in 2:
		heart.at(0.14 + 0.13 * i).grow(1.16, 0.04, SandActor.OUT).grow(1.0, 0.08)
	(
		heart
		. at(0.42)
		. fly(over(0, 0), 0.22, SandActor.SOFT, 50.0)
		. grow(1.5, 0.08, SandActor.OUT)
		. meanwhile()
		. crumble(0.18, Vector2.ZERO, 0.0)
	)
	tail(heart, 0.42, 0.22, 150)
	line(
		span(hang, over(0, 0), 20.0),
		0.44,
		0.20,
		0.10,
		140,
		{"hue": hues(UiPalette.SIGNAL_RED), "area": Vector2(1, 1), "size": 2.8}
	)
	line(
		round_path(over(0, 0), Vector2(58, 22), 0.0, 2.0),
		0.62,
		0.12,
		0.14,
		160,
		{"hue": hues(UiPalette.SIGNAL_RED), "size": 3.0}
	)
