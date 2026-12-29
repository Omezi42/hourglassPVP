extends SandPlay
## ヴォールトの効果(GameDesign.md 9章): 被弾で、駒の前に砂の金庫が現れて取っ手が回り、
## 扉が手前へ開いて、中から金の砂の塊が山なりに対象へ飛び、明るい波紋が広がる


func _init() -> void:
	hit = .78
	total = 1.10


func forms() -> Array:
	return [
		SandForms.part(card, "door", func(at: Vector2) -> bool: return at.length() >= 0.21),
		SandForms.part(card, "dial", func(at: Vector2) -> bool: return at.length() < 0.21),
		SandForms.disc()
	]


func open() -> void:
	var gold := hues(UiPalette.GOLD)
	var hold := near(0, 4)
	var safe := actor(
		120.0,
		hold + Vector2(-54, 0) * zoom,
		{"shape": forms()[0], "source": from, "pivot": Vector2(-0.45, 0)}
	)
	safe.form(0.18).at(0.42).size(Vector2(0.16, 1.06), 0.12, SandActor.SOFT).at(0.78).crumble(
		0.28, Vector2.ZERO, 60.0
	)
	var dial := actor(120.0, hold, {"shape": forms()[1], "source": from})
	(
		dial
		. form(0.18)
		. at(0.16)
		. turn(PI * 0.6, 0.10, SandActor.OVER)
		. turn(-PI * 0.5, 0.12, SandActor.OVER)
		. at(0.42)
		. crumble(0.10)
	)
	puff(
		hold,
		0.46,
		50,
		Vector2(0, -40),
		{"hue": gold, "area": Vector2(24, 24), "wild": Vector2(160, 140), "life": 0.3}
	)
	var lump := actor(44.0, hold, {"shape": forms()[2], "hue": gold})
	lump.at(0.42).form(0.08).at(0.50).fly(over(0, 10), 0.28, SandActor.SOFT, 60.0).crumble(0.08)
	tail(lump, 0.50, 0.28, 130, {"hue": gold, "area": Vector2(12, 12)})
