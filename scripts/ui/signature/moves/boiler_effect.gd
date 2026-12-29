extends SandPlay
## ボイラーの効果(GameDesign.md 9章): 設置で、駒の頭上で砂のやかんが震えて注ぎ口から湯気を噴き、
## 湯気のかたまりが山なりに自分の体力の溝へ流れ着いて、明るい波紋が広がる


func _init() -> void:
	hit = .60
	total = .82
	up = 150.0


func open() -> void:
	var steam := hues(UiPalette.STEAM)
	var hang := near(0, 88)
	var pot := actor(96.0, hang, {"source": from})
	pot.form(0.14).at(0.12).shake(Vector2(3, 2), 10.0, 0.36).at(0.52).crumble(
		0.28, Vector2.ZERO, 80.0
	)
	var spout := hang + Vector2(-48, -8) * zoom
	jet(
		spout,
		0.16,
		0.30,
		110,
		Vector2(-120, -170),
		{
			"hue": steam,
			"area": Vector2(4, 4),
			"wild": Vector2(70, 60),
			"fall": -0.1,
			"life": 0.4,
			"size": 3.4
		}
	)
	flow(
		spout + Vector2(-20, -30) * zoom,
		targets[0],
		0.26,
		0.34,
		230,
		40.0,
		{"hue": steam, "area": Vector2(18, 14), "spread": Vector2(24, 6), "lag": 0.45, "size": 4.0}
	)
