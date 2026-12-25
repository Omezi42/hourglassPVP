extends SandPlay
## 注ぎ砂(GameDesign.md 9章): 対象の駒の足元から砂が渦を巻いて上へ戻り、くすんだ波紋が縮む。
## 続いて頭上に砂のじょうろが現れて傾き、注ぎ口から砂がしぶきになって駒へ降り注ぎ、足元から縁まで満ちて明るい波紋が広が
## る


func _init() -> void:
	hit = .54
	total = .76


func forms() -> Array:
	return [SandForms.part(card, "can", func(at: Vector2) -> bool: return at.x > -0.2)]


func open() -> void:
	if style == CardEnums.EffectVisualStyle.DRAIN:
		flow(from, base(0), 0.0, 0.22, 90, 30.0, {"spread": Vector2(44, 8)})
		for arm in 2:
			var climb := func(k: float) -> Vector2:
				return (
					base(0)
					+ Vector2(sin(k * TAU * 1.5 + PI * arm) * (54.0 - 20.0 * k), -138.0 * k) * zoom
				)
			trace(
				climb,
				0.12,
				0.40,
				190,
				Vector2(0, -50),
				{
					"hue": body(),
					"area": Vector2(6, 5),
					"wild": Vector2(30, 30),
					"fall": 0.0,
					"size": 3.8,
					"life": 0.3
				}
			)
		return
	var hang := crest(0, 92, 46.0)
	var slide := (targets[0].x - hang.x) / zoom + 46.0
	var can := actor(112.0, hang, {"shape": forms()[0], "source": from})
	(
		can
		. turn(0.5, 0.0)
		. form(0.16)
		. at(0.16)
		. turn(-0.25, 0.12, SandActor.OVER)
		. at(0.28)
		. sway(0.08, 3.0, 0.24)
		. at(0.54)
		. crumble(0.22, Vector2.ZERO, 70.0)
	)
	flow(from, hang, 0.0, 0.18, 70, 20.0, {"spread": Vector2(40, 30)})
	jet(
		hang + Vector2(-34, 4) * zoom,
		0.24,
		0.26,
		230,
		Vector2(-50.0 + slide * 2.4, 210),
		{
			"area": Vector2(16, 5),
			"wild": Vector2(90, 60),
			"floor": base(0).y + 4.0,
			"size": 3.8,
			"life": 0.5
		}
	)
	trace(
		span(base(0), over(0, 60)),
		0.32,
		0.22,
		130,
		Vector2.ZERO,
		{"area": Vector2(48, 4), "wild": Vector2(20, 30), "fall": 0.0, "size": 3.6, "life": 0.22}
	)
