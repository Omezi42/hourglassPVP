extends SandPlay
## フロスト(GameDesign.md 9章): 離した位置から冷たい砂の息が流れて相手の駒へ届き、
## くすんだ波紋が縮む。続いて砂の手袋が駒へ触れると、足元から霜の棘が輪になって伸びて凍りつく


func _init() -> void:
	hit = .52
	total = .74


func forms() -> Array:
	return [SandShape.of(card), SandForms.thorn(0.22)]


func open() -> void:
	var ice := hues(UiPalette.CRYSTAL)
	if style == CardEnums.EffectVisualStyle.DRAIN:
		flow(
			from,
			over(0, 0),
			0.02,
			0.48,
			330,
			10.0,
			{
				"hue": ice,
				"area": Vector2(20, 14),
				"spread": Vector2(46, 50),
				"lag": 0.5,
				"size": 3.4
			}
		)
		trace(
			round_path(over(0, 0), Vector2(64, 40), 0.0, 1.5),
			0.24,
			0.28,
			120,
			Vector2(0, 20),
			{"hue": ice, "fall": 0.05, "life": 0.4, "wild": Vector2(50, 40)}
		)
		return
	var way := side_of(0)
	var mitt := actor(84.0, over(0, 40, 70.0), {"source": from, "hue": ice})
	(
		mitt
		. form(0.14)
		. at(0.12)
		. fly(over(0, 4, 26.0), 0.16, SandActor.IN)
		. at(0.44)
		. by(Vector2(30, -20), 0.12, SandActor.OUT)
		. crumble(0.14, Vector2.ZERO, 40.0)
	)
	for i in 7:
		var lean := lerpf(-0.8, 0.8, i / 6.0)
		var spot := base(0, lean * 70.0) + Vector2(0, 8.0 * cos(lean * 1.6)) * zoom
		var spike := actor(
			62.0 - 20.0 * absf(lean),
			spot,
			{
				"shape": forms()[1],
				"source": spot,
				"hue": ice,
				"pivot": Vector2(0, 0.48),
				"turn": lean * 0.7
			}
		)
		(
			spike
			. size(Vector2(0.7, 0.1), 0.0)
			. at(0.30 + 0.03 * i)
			. form(0.06)
			. meanwhile()
			. size(Vector2.ONE, 0.10, SandActor.OVER)
			. at(0.58)
			. crumble(0.16, Vector2.ZERO, 60.0)
		)
