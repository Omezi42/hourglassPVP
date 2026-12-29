extends SandPlay
## 刻限(GameDesign.md 9章): 対象の頭上に燃える砂の時計が現れて針が一息に回り、零時で駒へ落ちて砂がは
## じける。続く攻撃できるようにする効果では、足元から相手の側へ火の筋が走って明るい波紋が広がる


func _init() -> void:
	hit = .54
	total = .76


func forms() -> Array:
	return [SandShape.of(card), SandForms.thorn(0.2)]


func open() -> void:
	if style != CardEnums.EffectVisualStyle.STRIKE:
		for i in 3:
			var start := base(0, -34.0 + 34.0 * i)
			trace(
				span(start, start + Vector2(0, ahead() * 130.0) * zoom),
				0.20 + 0.05 * i,
				0.26,
				120,
				Vector2(0, ahead() * 60.0),
				{
					"hue": fire(),
					"area": Vector2(5, 4),
					"wild": Vector2(26, 30),
					"fall": 0.0,
					"life": 0.32,
					"size": 3.8
				}
			)
		return
	var hang := crest(0, 96) + Vector2(0, 10) * zoom
	var clock := actor(96.0, hang, {"source": from, "hue": fire()})
	clock.form(0.16).at(0.42).by(Vector2(0, -10), 0.05).fly(over(0, 0), 0.07, SandActor.IN).crumble(
		0.10
	)
	var needle := actor(
		34.0,
		hang + Vector2(-2, 6) * zoom,
		{
			"shape": forms()[1],
			"source": from,
			"pivot": Vector2(0, 0.45),
			"hue": [Color.WHITE, colors[0], colors[1]]
		}
	)
	(
		needle
		. at(0.08)
		. form(0.08)
		. at(0.14)
		. spin(TAU * 2.0, 0.28, SandActor.IN)
		. at(0.42)
		. by(Vector2(0, -10), 0.05)
		. fly(over(0, 0), 0.07, SandActor.IN)
		. crumble(0.06)
	)
	jet(
		hang + Vector2(20, -30) * zoom,
		0.12,
		0.30,
		70,
		Vector2(30, -140),
		{"hue": fire(), "area": Vector2(16, 8), "wild": Vector2(60, 60), "fall": 0.0, "life": 0.28}
	)
