extends SandPlay
## セージの登場(GameDesign.md 9章): 登場で、砂のとんがり帽子が左右に揺れながらふわりと舞い降りて駒の
## 頭に載り、つばの下から水色の砂の玉が1つ昇って消える(砂術を軽くする印)


func _init() -> void:
	hit = .30
	total = 1.04
	up = 262.0


func sound() -> int:
	return SoundBank.Sfx.SIG_SAGE


func forms() -> Array:
	return [SandShape.of(card), SandForms.disc()]


func open() -> void:
	var head := near(0, 140)
	var hat := actor(112.0, near(26, 262), {"source": near(26, 290)})
	hat.at(0.20).form(0.18).at(0.26).fly(near(-12, 210), 0.16, SandActor.SOFT).fly(
		head, 0.14, SandActor.IN
	)
	(
		hat
		. at(0.26)
		. turn(0.22, 0.10)
		. turn(-0.18, 0.12)
		. turn(0.08, 0.08)
		. at(0.56)
		. size(Vector2(1.12, 0.84), 0.05)
		. size(Vector2.ONE, 0.10, SandActor.OVER)
	)
	hat.at(0.84).crumble(0.20, Vector2.ZERO, 90.0)
	puff(
		head + Vector2(0, 30) * zoom,
		0.56,
		30,
		Vector2(0, -20),
		{"area": Vector2(46, 4), "wild": Vector2(180, 60)}
	)
	var bead := actor(22.0, near(0, 92), {"shape": forms()[1], "hue": hues(UiPalette.COST)})
	bead.at(0.60).form(0.08).at(0.64).fly(near(58, 214), 0.28, SandActor.SOFT).crumble(
		0.12, Vector2.ZERO, -40.0
	)
	tail(bead, 0.64, 0.28, 50, {"hue": hues(UiPalette.COST), "area": Vector2(4, 4)})
