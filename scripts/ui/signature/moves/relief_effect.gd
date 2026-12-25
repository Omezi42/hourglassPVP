extends SandPlay
## リリーフの効果(GameDesign.md 9章): 設置で、相手の駒の1体ずつから淡い砂が立ちのぼり、
## 順に自分の体力の溝へ流れ込んで(筋の数が回復量)、最後の筋が届いたところで明るい波紋が広がる


func _init() -> void:
	hit = .62
	total = .94


func open() -> void:
	var pale := hues(UiPalette.HEALTH)
	for i in foes.size():
		var leave := 0.04 + 0.18 * i / maxf(1.0, foes.size() - 1.0)
		var spot := foes[i] + Vector2(0, 60) * zoom
		jet(
			spot,
			leave,
			0.16,
			50,
			Vector2(0, -170),
			{"hue": pale, "area": Vector2(30, 4), "wild": Vector2(30, 60), "fall": -0.1}
		)
		flow(
			foes[i],
			targets[0],
			leave + 0.04,
			hit - 0.08 - leave,
			240,
			50.0,
			{
				"hue": pale,
				"area": Vector2(20, 30),
				"spread": Vector2(10, 4),
				"size": 4.4,
				"lag": 0.35
			}
		)
	var kit := actor(76.0, near(0, 92), {"source": from})
	kit.form(0.16).at(0.14).sway(0.10, 2.0, 0.30).at(0.52).crumble(0.36, Vector2.ZERO, 60.0)
