extends SandPlay
## ガードの登場(GameDesign.md 9章): 登場で、砂の大きな兜が駒の頭上から降りて足元へどっしりと据わり、
## 砂ぼこりが左右へ押し出されて、ひと呼吸おいて崩れ落ちる(守護の印)


func _init() -> void:
	hit = .30
	total = 1.02
	up = 190.0


func sound() -> int:
	return SoundBank.Sfx.SIG_GUARD


func open() -> void:
	var helm := actor(142.0, near(0, 190), {"source": near(0, 250)})
	var seat := near(0, 66)
	helm.form(0.20).at(0.20).fly(seat, 0.12, SandActor.IN).shake(Vector2(0, 8), 1.5, 0.18)
	helm.at(0.68).crumble(0.32, Vector2.ZERO, 100.0)
	for way: float in [-1.0, 1.0]:
		var push := {
			"hue": dust(from),
			"area": Vector2(16, 5),
			"wild": Vector2(240, 110),
			"floor": from.y + 8.0,
			"size": 4.0,
			"life": 0.5
		}
		puff(near(way * 42.0, 0), 0.32, 64, Vector2(way * 400.0, -130), push)
	ripple(from, 138.0, 0.32)
