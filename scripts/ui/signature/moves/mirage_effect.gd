extends SandPlay
## ミラージュの効果(GameDesign.md 9章): 設置で、駒の頭上を砂のらくだが揺らめきながら横切り、
## 陽炎のような砂の波が盤面へ広がって、届いた駒から順に像がゆがんで入れ替わり、波紋が回る


func _init() -> void:
	hit = .56
	total = .78


func sound() -> int:
	return SoundBank.Sfx.SIG_MIRAGE


func open() -> void:
	arrive_in_turn(0.36, true)
	var camel := actor(112.0, near(-60, 66), {"source": from})
	camel.form(0.14).at(0.08).by(Vector2(110, 0), 0.44, SandActor.SOFT).at(0.10)
	for i in 3:
		camel.size(Vector2(1.08, 0.94), 0.07).size(Vector2(0.94, 1.05), 0.07)
	camel.at(0.52).crumble(0.24, Vector2(50, 0), 20.0)
	for arm in 3:
		trace(
			spiral(foot, TAU * arm / 3.0, 1.2, reach() * 1.05),
			0.10,
			0.44,
			220,
			Vector2(0, -60),
			{
				"hue": hues(UiPalette.GOLD) + colors,
				"area": Vector2(12, 5),
				"wild": Vector2(30, 40),
				"fall": 0.1,
				"size": 3.8,
				"life": 0.34
			}
		)
	for i in targets.size():
		for row in 4:
			var y := 50.0 - 34.0 * row
			var wavy := func(k: float) -> Vector2:
				return over(i, y + sin(k * TAU * 1.5 + row) * 7.0, lerpf(-54.0, 54.0, k))
			line(
				wavy,
				arrival(i) - 0.10 + 0.02 * row,
				0.08,
				0.14,
				60,
				{"hue": hues(UiPalette.GOLD), "area": Vector2(1, 1), "size": 3.0}
			)
