extends SandPlay
## ブレイズの効果(GameDesign.md 9章): 落砂で、駒の足元の左右から炎の砂が縁を駆け上がり、
## 頭上で合わさって一度大きく燃え立ち、明るい波紋が広がる


func _init() -> void:
	hit = .34
	total = .64
	up = 150.0


func open() -> void:
	var hot := {
		"hue": fire(),
		"area": Vector2(6, 5),
		"wild": Vector2(40, 60),
		"fall": -0.15,
		"size": 3.6,
		"life": 0.3
	}
	for way: float in [-1.0, 1.0]:
		var edge := func(k: float) -> Vector2:
			return foot + Vector2(way * 66.0 * cos(k * PI * 0.5), -172.0 * k) * zoom
		trace(edge, 0.0, 0.22, 190, Vector2(0, -60), hot)
	var blaze := actor(
		104.0, near(0, 60), {"source": near(0, 40), "hue": fire(), "pivot": Vector2(0, 0.45)}
	)
	(
		blaze
		. size(Vector2(0.4, 0.2), 0.0)
		. at(0.16)
		. form(0.08)
		. meanwhile()
		. size(Vector2(1.12, 1.2), 0.14, SandActor.OUT)
		. size(Vector2(0.96, 0.94), 0.08)
		. size(Vector2.ONE, 0.06)
		. at(0.42)
		. crumble(0.22, Vector2.ZERO, -70.0)
	)
	jet(
		near(0, 96),
		0.28,
		0.14,
		60,
		Vector2(0, -220),
		{"hue": fire(), "area": Vector2(22, 8), "wild": Vector2(110, 80), "fall": 0.0, "life": 0.3}
	)
