extends SandPlay
## タイムボムの効果(GameDesign.md 9章): 余砂で、小山の上に砂の時限爆弾が据わって震えを強め、
## 零時に大きく爆ぜて、火の砂が相手の駒それぞれと相手の体力の溝へ飛び散って当たる


func _init() -> void:
	hit = .60
	total = .82


func open() -> void:
	var core := near(0, -14)
	var bomb := actor(112.0, core, {"source": foot})
	(
		bomb
		. form(0.16)
		. at(0.14)
		. shake(Vector2(2, 1), 4.0, 0.10)
		. shake(Vector2(5, 3), 6.0, 0.12)
		. at(0.32)
		. grow(0.86, 0.05)
		. grow(1.5, 0.04, SandActor.OUT)
		. meanwhile()
		. crumble(0.12, Vector2.ZERO, 0.0)
	)
	puff(
		core,
		0.38,
		210,
		Vector2(0, -90),
		{
			"hue": fire() + [UiPalette.POWDER_SOOT],
			"wild": Vector2(980, 760),
			"size": 4.6,
			"life": 0.55
		}
	)
	ripple(foot, 210.0, 0.38)
	for i in targets.size():
		trace(
			span(core, targets[i], -40.0),
			0.38,
			0.22,
			170,
			Vector2.ZERO,
			{
				"hue": fire(),
				"area": Vector2(8, 8),
				"wild": Vector2(60, 60),
				"size": 4.0,
				"life": 0.3
			}
		)
