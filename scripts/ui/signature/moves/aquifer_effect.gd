extends SandPlay
## アクイファーの効果(GameDesign.md 9章): 相手の砂が上へ戻るたび、駒の足元に寝かせた水の面が開いて波
## 打ち、そこから雫まじりの水が湧き上がって駒を包み、明るい波紋が広がる


func _init() -> void:
	hit = .44
	total = .66


func open() -> void:
	var blue := water()
	var deep := {"hue": blue, "area": Vector2(5, 3), "size": 3.4}
	for i in 3:
		line(
			round_path(foot, Vector2(34 + 22 * i, 10 + 6.5 * i), PI * i * 0.6, 1.0),
			0.02 + 0.05 * i,
			0.22,
			0.26,
			100,
			deep
		)
	jet(
		foot,
		0.16,
		0.26,
		260,
		Vector2(0, -330),
		{
			"hue": blue,
			"area": Vector2(44, 5),
			"wild": Vector2(50, 90),
			"size": 3.8,
			"life": 0.42,
			"floor": foot.y + 5.0
		}
	)
	for way: float in [-1.0, 1.0]:
		var rise := func(k: float) -> Vector2:
			return foot + Vector2(way * 58.0 * cos(k * PI * 0.5), -130.0 * k) * zoom
		trace(
			rise,
			0.20,
			0.24,
			90,
			Vector2(0, -40),
			{"hue": blue, "area": Vector2(5, 5), "wild": Vector2(40, 40), "life": 0.3, "size": 3.6}
		)
