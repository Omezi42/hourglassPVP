extends SandPlay
## 爆心(GameDesign.md 9章): 味方の駒の足元へ砂の輪が三重に狭まり、駒の中から砂の爆発の像が弾け、
## ひと呼吸おいてもう一度大きく爆ぜる


func _init() -> void:
	hit = .46
	total = .95


func open() -> void:
	for i in 3:
		line(
			round_path(base(0), Vector2(150 - 40 * i, 48 - 13 * i), PI * 0.5 * i, 1.0),
			0.02 + 0.10 * i,
			0.12,
			0.14,
			150,
			{"hue": fire(), "area": Vector2(3, 2), "size": 3.6}
		)
	for i in 2:
		var beat := 0.46 + 0.22 * i
		var blast := actor(
			120.0 + 40.0 * i,
			over(0, -40),
			{"source": over(0, -20), "hue": fire(), "pivot": Vector2(0, 0.35)}
		)
		(
			blast
			. grow(0.3, 0.0)
			. at(beat - 0.03)
			. form(0.03)
			. at(beat)
			. grow(1.15, 0.07, SandActor.OUT)
			. at(beat + 0.08)
			. crumble(0.16, Vector2.ZERO, -30.0)
		)
		puff(
			over(0, -20),
			beat,
			110 + 60 * i,
			Vector2(0, -180),
			{
				"hue": fire() + [UiPalette.POWDER_SOOT],
				"wild": Vector2(760 + 160 * i, 520),
				"floor": base(0).y + 6.0,
				"size": 4.4,
				"life": 0.5
			}
		)
		ripple(base(0), 130.0 + 70.0 * i, beat)
