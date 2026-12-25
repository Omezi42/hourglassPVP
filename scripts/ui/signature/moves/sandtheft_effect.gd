extends SandPlay
## 砂盗み(GameDesign.md 9章): 離した位置に覆面の盗っ人の顔が現れて相手の駒へ忍び寄り、
## 横切りざまに砂を引き抜いてくすんだ波紋が縮み、盗んだ砂を引いて元の位置へ戻る


func _init() -> void:
	hit = .46
	total = .94


func open() -> void:
	var way := side_of(0)
	var thief := actor(92.0, from, {"flip": way < 0.0})
	thief.form(0.14).at(0.12).fly(over(0, 0, -way * 84.0), 0.22, SandActor.SOFT, 20.0)
	(
		thief
		. at(0.38)
		. fly(over(0, 0, way * 60.0), 0.09, SandActor.IN)
		. at(0.50)
		. fly(from, 0.30, SandActor.SOFT, 50.0)
		. at(0.80)
		. crumble(0.14, Vector2.ZERO, 40.0)
	)
	puff(
		over(0, 0),
		0.44,
		60,
		Vector2(way * 260.0, -60),
		{
			"area": Vector2(30, 34),
			"wild": Vector2(160, 120),
			"hue": hues(UiPalette.GOLD),
			"size": 3.8
		}
	)
	flow(
		over(0, 0),
		from,
		0.46,
		0.38,
		240,
		50.0,
		{
			"area": Vector2(36, 40),
			"spread": Vector2(18, 14),
			"lag": 0.45,
			"hue": hues(UiPalette.GOLD),
			"size": 3.8
		}
	)
