extends SandPlay
## ミドルの登場(GameDesign.md 9章): 登場で、くぼみの縁に紫の砂の玉が5つ灯って輪を描いて回り、
## 駒の中心へ順に吸い込まれて、一瞬だけ砂の髑髏が浮かぶ(総量5で毒砂を持つ印)


func _init() -> void:
	hit = .30
	total = 1.18


func sound() -> int:
	return SoundBank.Sfx.SIG_MIDDLE


func forms() -> Array:
	return [SandShape.of(card), SandForms.disc()]


func open() -> void:
	var middle := near(0, 78)
	for i in 5:
		var angle := -PI * 0.5 + TAU * i / 5.0
		var spot := middle + Vector2.from_angle(angle) * Vector2(94, 88) * zoom
		var bead := actor(24.0, spot, {"shape": forms()[1]})
		bead.at(0.06 + 0.05 * i).form(0.08).at(0.36)
		for step in range(1, 7):
			var k := step / 6.0
			var inward := 1.0 - k * k
			bead.fly(
				middle + Vector2.from_angle(angle + 2.6 * k) * Vector2(94, 88) * inward * zoom,
				0.075,
				SandActor.EVEN
			)
		bead.crumble(0.05, Vector2.ZERO, 0.0)
		tail(bead, 0.36, 0.45, 40, {"area": Vector2(4, 4)})
		puff(spot, 0.10 + 0.05 * i, 10, Vector2(0, -60))
	ripple(from, 116.0, 0.30)
	puff(middle, 0.82, 60, Vector2.ZERO, {"wild": Vector2(420, 360), "fall": 0.2, "life": 0.34})
	var skull := actor(92.0, middle, {"alpha": 0.9})
	(
		skull
		. grow(0.7, 0.0)
		. at(0.80)
		. form(0.08)
		. meanwhile()
		. grow(1.12, 0.12, SandActor.OUT)
		. at(0.98)
		. crumble(0.20, Vector2(0, -16), 0.0)
	)
