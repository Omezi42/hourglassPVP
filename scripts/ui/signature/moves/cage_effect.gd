extends SandPlay
## ケージの効果(GameDesign.md 9章): 設置で、砂の檻が駒の頭上から相手の駒へ飛んで、
## 上からすとんと被さり、弾んで据わって格子が震え、くすんだ波紋が縮む


func _init() -> void:
	hit = .38
	total = .76
	up = 116.0


func forms() -> Array:
	return [SandForms.lattice(card)]


func open() -> void:
	var steel := hues(UiPalette.STEEL)
	var bars := actor(136.0, near(0, 60), {"shape": forms()[0], "source": from, "hue": steel})
	(
		bars
		. grow(0.7, 0.0)
		. form(0.10)
		. at(0.07)
		. fly(over(0, 30), 0.19, SandActor.SOFT, 20.0)
		. meanwhile()
		. grow(1.0, 0.19)
		. at(0.28)
		. fly(over(0, -4), 0.10, SandActor.IN)
		. size(Vector2(1.06, 0.92), 0.03)
		. size(Vector2.ONE, 0.07, SandActor.OVER)
		. at(0.48)
		. shake(Vector2(3, 0), 4.0, 0.12)
		. at(0.60)
		. crumble(0.16, Vector2.ZERO, 80.0)
	)
	tail(bars, 0.07, 0.19, 110, {"hue": steel, "area": Vector2(40, 40)})
	puff(
		base(0),
		0.38,
		60,
		Vector2(0, -90),
		{
			"hue": dust(base(0)),
			"area": Vector2(60, 4),
			"wild": Vector2(260, 70),
			"floor": base(0).y + 5.0,
			"size": 4.0
		}
	)
