extends SandPlay
## ファウンテンの効果(GameDesign.md 9章): 味方が出るたび、ファウンテンの頭上に砂の蛇口が現れてハンド
## ルが回り、水が弧を描いて出た駒の頭へ降り注ぎ、しぶきが跳ねて明るい波紋が広がる


func _init() -> void:
	hit = .42
	total = .64
	up = 140.0


func forms() -> Array:
	return [
		SandForms.part(
			card, "tap", func(at: Vector2) -> bool: return not (at.x < -0.3 and at.y > 0.3)
		)
	]


func open() -> void:
	var way := side_of(0)
	var hang := near(0, 92)
	var tap := actor(96.0, hang, {"shape": forms()[0], "source": from, "flip": way > 0.0})
	tap.form(0.10).at(0.10).shake(Vector2(1, 2), 6.0, 0.30).at(0.42).crumble(
		0.22, Vector2.ZERO, 80.0
	)
	var spout := hang + Vector2(way * 40.0, 22) * zoom
	flow(
		spout,
		over(0, 40),
		0.12,
		0.34,
		300,
		60.0,
		{"hue": water(), "area": Vector2(6, 4), "spread": Vector2(16, 5), "lag": 0.5, "size": 4.0}
	)
	jet(
		over(0, 40),
		0.32,
		0.14,
		100,
		Vector2(0, -120),
		{
			"hue": water(),
			"area": Vector2(22, 5),
			"wild": Vector2(230, 90),
			"floor": base(0).y + 4.0,
			"size": 3.4
		}
	)
