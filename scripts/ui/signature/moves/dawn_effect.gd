extends SandPlay
## ドーンの効果(GameDesign.md 9章): 設置で、駒の頭上に砂の雄鶏が現れて胸を反らして鳴き、
## くちばしから声の輪が3つ広がって、朝焼けの砂が自分の体力の溝へ降りて明るい波紋が広がる


func _init() -> void:
	hit = .68
	total = .90
	up = 150.0


func forms() -> Array:
	return [SandShape.of(card), SandForms.hoop(0.06)]


func open() -> void:
	var glow_hue := hues(UiPalette.DAYBREAK)
	var cock := actor(100.0, near(10, 44), {"source": from, "pivot": Vector2(0.1, 0.45)})
	(
		cock
		. form(0.16)
		. at(0.14)
		. turn(-0.16, 0.08)
		. turn(0.34, 0.10, SandActor.OUT)
		. shake(Vector2(2, 0), 8.0, 0.22)
		. turn(0.0, 0.12)
		. at(0.60)
		. crumble(0.30, Vector2.ZERO, 80.0)
	)
	var beak := near(-44, 104)
	for i in 3:
		var wave := actor(44.0 + 18.0 * i, beak, {"shape": forms()[1], "hue": glow_hue})
		(
			wave
			. grow(0.3, 0.0)
			. at(0.28 + 0.08 * i)
			. form(0.03)
			. meanwhile()
			. by(Vector2(-46, -14), 0.18, SandActor.OUT)
			. meanwhile()
			. grow(1.0, 0.18)
			. crumble(0.08, Vector2.ZERO, 0.0)
		)
	flow(
		beak,
		targets[0],
		0.32,
		0.36,
		230,
		70.0,
		{
			"hue": glow_hue,
			"area": Vector2(12, 12),
			"spread": Vector2(30, 5),
			"lag": 0.5,
			"size": 4.0
		}
	)
