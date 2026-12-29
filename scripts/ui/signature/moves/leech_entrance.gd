extends SandPlay
## リーチの登場(GameDesign.md 9章): 登場で、立ち上がると砂の蛭が駒の足元を尺取り虫のように縮んでは伸
## びて這い進み、最後に首をもたげて噛みつくと、赤い砂が跳ねてくすんだ波紋が縮む


func _init() -> void:
	hit = .30
	total = 1.12
	up = 50.0


func sound() -> int:
	return SoundBank.Sfx.SIG_LEECH


func open() -> void:
	var start := from + Vector2(-130, -4) * zoom
	var worm := actor(92.0, start, {"source": start, "pivot": Vector2(0, 0.3), "flip": true})
	worm.at(0.28).form(0.14)
	for i in 3:
		var beat := 0.40 + 0.13 * i
		(
			worm
			. at(beat)
			. size(Vector2(0.72, 1.2), 0.06, SandActor.OUT)
			. size(Vector2(1.12, 0.92), 0.06)
			. at(beat + 0.05)
			. by(Vector2(46, 0), 0.08, SandActor.OUT)
		)
		puff(
			start + Vector2(20 + 46 * i, 6) * zoom,
			beat + 0.05,
			14,
			Vector2(-60, -60),
			{"hue": dust(from), "wild": Vector2(90, 40), "floor": from.y + 8.0, "size": 3.6}
		)
	worm.at(0.80).turn(-0.45, 0.07, SandActor.OUT).turn(0.25, 0.05, SandActor.IN).at(0.94).crumble(
		0.18, Vector2.ZERO, 70.0
	)
	puff(
		from + Vector2(50, -14) * zoom,
		0.92,
		46,
		Vector2(20, -160),
		{
			"hue": hues(UiPalette.HEALTH),
			"wild": Vector2(200, 110),
			"floor": from.y + 6.0,
			"size": 3.6
		}
	)
	glow_at(0.92, from + Vector2(46, -8) * zoom, 40.0, true)
