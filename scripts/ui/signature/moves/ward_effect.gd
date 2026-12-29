extends SandPlay
## ウォードの効果(GameDesign.md 9章): 設置で、駒から砂の護符が浮かび上がり、ひらひらと裏返りながら対
## 象へ飛んで胸に貼りつき、縁が光ったところで明るい波紋が広がる


func _init() -> void:
	hit = .62
	total = .94
	up = 140.0


func open() -> void:
	var charm := actor(72.0, near(0, 40), {"source": from})
	charm.form(0.18).at(0.0).fly(near(0, 96), 0.20, SandActor.OUT).at(0.22).fly(
		over(0, 4), 0.34, SandActor.SOFT, 46.0
	)
	charm.at(0.20).flap(3, 0.36, 0.1).at(0.22).sway(0.4, 1.5, 0.34)
	charm.at(0.56).grow(1.35, 0.06, SandActor.OUT).grow(1.0, 0.08).at(0.76).crumble(
		0.16, Vector2.ZERO, 50.0
	)
	tail(charm, 0.22, 0.34, 80)
	trace(
		round_path(over(0, 4), Vector2(36, 42), -PI * 0.5),
		0.58,
		0.14,
		70,
		Vector2.ZERO,
		{"hue": [Color.WHITE, colors[0]], "life": 0.2, "fall": 0.0, "wild": Vector2(20, 20)}
	)
