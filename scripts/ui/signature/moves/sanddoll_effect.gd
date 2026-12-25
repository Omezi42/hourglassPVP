extends SandPlay
## 砂人形(GameDesign.md 9章): 離した位置から砂が山なりに相手の駒の頭上へ注いで足元から積もり、
## 砂の人の頭の形になって駒にかぶさると、崩れた中で駒がモートに変わって波紋が回る


func _init() -> void:
	hit = .64
	total = .86


func open() -> void:
	flow(
		from,
		over(0, 60),
		0.02,
		0.44,
		330,
		70.0,
		{
			"hue": hues(UiPalette.GOLD),
			"area": Vector2(16, 12),
			"spread": Vector2(24, 8),
			"lag": 0.6,
			"size": 4.0
		}
	)
	jet(
		over(0, 56),
		0.20,
		0.30,
		220,
		Vector2(0, 260),
		{
			"hue": hues(UiPalette.GOLD),
			"area": Vector2(34, 6),
			"wild": Vector2(30, 60),
			"floor": base(0).y + 4.0,
			"size": 4.0,
			"life": 0.45
		}
	)
	var head := actor(
		132.0, base(0), {"source": base(0), "pivot": Vector2(0, 0.48), "hue": hues(UiPalette.GOLD)}
	)
	(
		head
		. size(Vector2(1.2, 0.1), 0.0)
		. at(0.24)
		. form(0.14)
		. meanwhile()
		. size(Vector2.ONE, 0.26, SandActor.OUT)
		. at(0.54)
		. size(Vector2(1.06, 0.94), 0.05)
		. at(0.62)
		. crumble(0.22, Vector2.ZERO, 110.0)
	)
