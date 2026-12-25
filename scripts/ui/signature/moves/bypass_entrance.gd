extends SandPlay
## 抜け道の登場(GameDesign.md 9章): 登場で、駒の足元に砂の迷路が寝て浮かび、光の筋が曲がり角を1つず
## つ抜けて相手の側へ走り、先に矢じりが灯る(守護の脇をすり抜ける印)


func _init() -> void:
	hit = .30
	total = 1.12


func sound() -> int:
	return SoundBank.Sfx.SIG_BYPASS


func forms() -> Array:
	return [SandShape.of(card), SandForms.thorn(0.6)]


func open() -> void:
	var forth := ahead()
	var maze := actor(210.0, from, {"flat": 0.36})
	maze.at(0.30).form(0.20).at(0.86).crumble(0.24, Vector2.ZERO, 0.0)
	ripple(from, 116.0, 0.30)
	var corners := [
		Vector2(0, 14),
		Vector2(88, 14),
		Vector2(88, forth * 46),
		Vector2(118, forth * 46),
		Vector2(118, forth * 128)
	]
	var bright := {
		"hue": [Color.WHITE, colors[0]],
		"area": Vector2(3, 3),
		"wild": Vector2(16, 16),
		"fall": 0.0,
		"life": 0.42,
		"size": 3.6
	}
	for i in 4:
		trace(
			span(from + corners[i] * zoom, from + corners[i + 1] * zoom),
			0.46 + 0.09 * i,
			0.09,
			70,
			Vector2.ZERO,
			bright
		)
	var tip := actor(
		30.0,
		from + corners[4] * zoom,
		{
			"shape": forms()[1],
			"turn": 0.0 if forth < 0.0 else PI,
			"hue": [Color.WHITE, colors[0], colors[1]]
		}
	)
	tip.at(0.80).form(0.05).by(Vector2(0, forth * 26.0), 0.14, SandActor.OUT).at(0.96).crumble(
		0.14, Vector2.ZERO, 0.0
	)
