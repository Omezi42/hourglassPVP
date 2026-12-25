extends SandPlay
## 逆さ砂(GameDesign.md 9章): 砂の矢印が2本、駒の左右を取り巻いて半回転し、回りきったところで対象が
## 返る。続く総量+1では、頭上から砂粒が1つ降りて明るい波紋が広がる


func _init() -> void:
	hit = .24
	total = .56


func forms() -> Array:
	return [SandShape.of(card), SandForms.disc()]


func open() -> void:
	if style == CardEnums.EffectVisualStyle.SPIN:
		var arrows := actor(196.0, over(0, 0), {"source": from, "turn": -0.5})
		arrows.form(0.10).at(0.02).spin(PI, 0.34, SandActor.SOFT).at(0.30).crumble(
			0.22, Vector2(0, -20), 20.0
		)
		trace(
			round_path(over(0, 0), Vector2(88, 88), -PI * 0.5, 0.6),
			0.02,
			0.26,
			110,
			Vector2.ZERO,
			{"wild": Vector2(60, 60), "fall": 0.1, "life": 0.3}
		)
		trace(
			round_path(over(0, 0), Vector2(88, 88), PI * 0.5, 0.6),
			0.02,
			0.26,
			110,
			Vector2.ZERO,
			{"wild": Vector2(60, 60), "fall": 0.1, "life": 0.3}
		)
		return
	var bead := actor(24.0, over(0, 130), {"shape": forms()[1]})
	bead.form(0.08).at(0.06).fly(over(0, 40), 0.18, SandActor.IN).crumble(0.08)
	tail(bead, 0.06, 0.18, 40)
