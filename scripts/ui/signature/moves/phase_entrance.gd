extends SandPlay
## フェイズの登場(GameDesign.md 9章): 登場で、駒の左右から赤い砂の稲妻が2本走り、
## 頭上で×の字に交差して閃いてから、砂になって降りかかる(総量5で戦闘ダメージ2倍の印)


func _init() -> void:
	hit = .30
	total = .86


func sound() -> int:
	return SoundBank.Sfx.SIG_PHASE


func open() -> void:
	var cross := near(0, 138)
	for way: float in [-1.0, 1.0]:
		var bolt := actor(
			104.0,
			cross + Vector2(way * 190.0, -30) * zoom,
			{
				"flip": way > 0.0,
				"turn": way * 0.5,
				"source": cross + Vector2(way * 230.0, -40) * zoom
			}
		)
		bolt.at(0.08).form(0.14).at(0.24).fly(cross, 0.10, SandActor.IN).meanwhile().turn(
			way * -0.25, 0.10
		)
		bolt.at(0.38).shake(Vector2(4, 3), 4.0, 0.14).at(0.54).crumble(0.28, Vector2.ZERO, 130.0)
		tail(bolt, 0.24, 0.10, 60, {"size": 3.6})
	puff(
		cross,
		0.34,
		90,
		Vector2(0, -20),
		{
			"hue": [Color.WHITE, colors[0], colors[1]],
			"wild": Vector2(640, 420),
			"fall": 0.3,
			"life": 0.36,
			"size": 3.8
		}
	)
	ripple(from, 122.0, 0.34)
