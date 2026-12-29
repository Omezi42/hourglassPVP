extends SandPlay
## 時の逆流(GameDesign.md 9章): 自分の体力の溝の上に砂の砂時計が現れて、重たげに上下に半回転し、
## 返りきった瞬間に数値が入れ替わる。続いて上へ回った砂が下へ流れ落ちる


func _init() -> void:
	hit = .56
	total = 1.08


func forms() -> Array:
	return [motif("sand"), SandShape.of(card)]


func open() -> void:
	var hang := targets[0] + Vector2(0, ahead() * 84.0) * zoom
	var dial := actor(150.0, hang, {"shape": forms()[1], "source": from, "alpha": 0.7})
	dial.form(0.24).at(0.10).spin(-TAU, 0.50, SandActor.SOFT).at(0.60).crumble(
		0.24, Vector2.ZERO, 40.0
	)
	var glass := actor(92.0, hang, {"shape": forms()[0], "source": from})
	glass.form(0.24).at(0.22).turn(PI, 0.34, SandActor.OVER).at(0.84).crumble(
		0.24, Vector2.ZERO, 60.0
	)
	flow(from, hang, 0.0, 0.24, 120, 30.0, {"spread": Vector2(40, 40)})
	jet(
		hang,
		0.58,
		0.34,
		130,
		Vector2(0, 60),
		{
			"area": Vector2(3, 3),
			"wild": Vector2(24, 20),
			"floor": maxf(targets[0].y, hang.y + 40.0 * zoom),
			"life": 0.5
		}
	)
