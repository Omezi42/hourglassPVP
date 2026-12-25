extends SandPlay
## ゼロアワーの効果(GameDesign.md 9章): 設置で、駒の頭上に砂の月が昇り、相手の列の足元に寝た大きな文
## 字盤の針が回って、二本が零時で重なった瞬間に各駒の砂がすべて上へ昇る


func _init() -> void:
	hit = .80
	total = 1.02
	up = 150.0


func sound() -> int:
	return SoundBank.Sfx.SIG_ZERO_HOUR


func forms() -> Array:
	return [SandShape.of(card), SandForms.hoop(0.05), SandForms.thorn(0.16)]


func open() -> void:
	var moon := actor(94.0, near(0, 40), {"source": from})
	moon.form(0.16).meanwhile().fly(near(0, 96), 0.30, SandActor.OUT).at(0.74).crumble(
		0.28, Vector2.ZERO, 70.0
	)
	var middle := Vector2.ZERO
	for i in targets.size():
		middle += base(i) / targets.size()
	var dial := actor(420.0, middle, {"shape": forms()[1], "source": middle, "flat": 0.30})
	dial.at(0.08).form(0.24).at(0.80).crumble(0.22, Vector2(0, -20), -40.0)
	for i in 2:
		var needle := actor(
			180.0 - 60.0 * i,
			middle,
			{
				"shape": forms()[2],
				"source": middle,
				"flat": 0.30,
				"pivot": Vector2(0, 0.48),
				"turn": -TAU * (2.0 - 1.4 * i)
			}
		)
		needle.at(0.16).form(0.14).at(0.26).turn(0.0, 0.52, SandActor.IN).at(0.80).crumble(
			0.18, Vector2.ZERO, 0.0
		)
	ripple(middle, 210.0, 0.78)
	for i in targets.size():
		jet(
			base(i),
			0.72,
			0.22,
			170,
			Vector2(0, -330),
			{
				"area": Vector2(30, 5),
				"wild": Vector2(30, 110),
				"fall": 0.05,
				"size": 3.8,
				"life": 0.5
			}
		)
