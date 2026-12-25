extends SandPlay
## パイパーの効果(GameDesign.md 9章): 設置で、駒の頭上に砂のト音記号が立って拍に合わせて揺れ、
## 砂の音符が近い駒から順に飛んで足元を回り、届いた駒が寝返って波紋が回る


func _init() -> void:
	hit = .56
	total = .78
	up = 114.0


func sound() -> int:
	return SoundBank.Sfx.SIG_PIPER


func forms() -> Array:
	return [SandShape.of(card), motif("chorus", SandShape.COARSE)]


func open() -> void:
	arrive_in_turn(0.42, true)
	var hang := near(0, 90)
	var clef := actor(108.0, hang, {"source": from, "pivot": Vector2(0, 0.4)})
	clef.by(Vector2(0, 40), 0.0).form(0.14).at(0.08).sway(0.22, 2.0, 0.44).at(0.54).crumble(
		0.24, Vector2.ZERO, 80.0
	)
	for i in targets.size():
		for beat in 2:
			var leave := arrival(i) - 0.30 + 0.06 * beat
			var note := actor(
				42.0 - 8.0 * beat, hang, {"shape": forms()[1], "hue": hues(UiPalette.GOLD)}
			)
			(
				note
				. at(leave - 0.04)
				. form(0.05)
				. at(leave)
				. fly(over(i, 0, -20.0 + 40.0 * beat), 0.24, SandActor.SOFT, 50.0)
				. meanwhile()
				. sway(0.3, 2.0, 0.24)
				. crumble(0.08)
			)
			tail(note, leave, 0.24, 50, {"hue": hues(UiPalette.GOLD), "area": Vector2(6, 6)})
		line(
			round_path(base(i), Vector2(56, 18), PI, 1.5),
			arrival(i) - 0.10,
			0.14,
			0.16,
			120,
			{"hue": hues(UiPalette.GOLD)}
		)
