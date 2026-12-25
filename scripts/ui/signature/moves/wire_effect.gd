extends SandPlay
## ワイヤーの効果(GameDesign.md 9章): 被弾で、駒の頭上に張った砂の線がびんと震えてまん中から弾け切れ
## 、砂の稲妻が駒へ落ちて明るい波紋が広がる


func _init() -> void:
	hit = .50
	total = .72
	up = 136.0


func open() -> void:
	var zap := hues(UiPalette.ZAP)
	var middle := near(0, 112)
	for i in 5:
		var bow := 14.0 if i % 2 == 0 else -14.0
		line(
			span(near(-92, 112), near(92, 112), bow * (1.0 - i * 0.12)),
			0.02 + 0.05 * i,
			0.02,
			0.03,
			90,
			{"area": Vector2(1, 1), "size": 2.8, "life": 0.07, "wild": Vector2(4, 4)}
		)
	puff(
		middle,
		0.28,
		60,
		Vector2.ZERO,
		{"hue": [Color.WHITE, UiPalette.ZAP], "wild": Vector2(520, 360), "size": 3.0, "life": 0.28}
	)
	for way: float in [-1.0, 1.0]:
		trace(
			span(middle, near(way * 96.0, 70)),
			0.28,
			0.12,
			60,
			Vector2(way * 40.0, 60),
			{"area": Vector2(2, 2), "life": 0.24}
		)
	var bolt := actor(104.0, middle, {"hue": zap, "source": middle})
	(
		bolt
		. at(0.26)
		. form(0.06)
		. at(0.36)
		. fly(near(0, 4), 0.10, SandActor.IN)
		. shake(Vector2(5, 0), 3.0, 0.08)
		. crumble(0.14, Vector2.ZERO, 40.0)
	)
	tail(bolt, 0.36, 0.10, 60, {"hue": zap})
