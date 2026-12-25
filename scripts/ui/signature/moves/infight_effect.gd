extends SandPlay
## 同士討ち(GameDesign.md 9章): 対象の駒の頭上の左右に砂の刀が2本現れて同時に振り下ろされ、
## 駒の上で交わって打ち合い、砂がはじける


func _init() -> void:
	hit = .40
	total = .62
	up = 100.0


func forms() -> Array:
	return [SandShape.of(card), motif("duelist")]


func open() -> void:
	for way: float in [-1.0, 1.0]:
		var blade := actor(
			100.0,
			over(0, -48, way * 56.0),
			{
				"shape": forms()[1],
				"source": from,
				"flip": way > 0.0,
				"pivot": Vector2(-0.42, 0.44),
				"turn": way * 0.6
			}
		)
		(
			blade
			. form(0.16)
			. at(0.12)
			. turn(way * 1.4, 0.14, SandActor.OUT)
			. at(0.30)
			. turn(-way * 0.35, 0.10, SandActor.IN)
			. at(0.40)
			. shake(Vector2(5, 0), 3.0, 0.08)
			. at(0.46)
			. crumble(0.16, Vector2(way * 40.0, 0), 60.0)
		)
	puff(
		over(0, 34),
		0.40,
		60,
		Vector2(0, -60),
		{
			"hue": [Color.WHITE, UiPalette.FUSE_SPARK, colors[0]],
			"wild": Vector2(520, 380),
			"size": 3.0,
			"life": 0.3
		}
	)
