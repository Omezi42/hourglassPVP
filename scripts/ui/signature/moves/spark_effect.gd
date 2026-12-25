extends SandPlay
## スパークの効果(GameDesign.md 9章): 攻撃のたびに、駒の頭上で砂の火打ち石が2つ打ち合わされて火花が
## 散り、こぼれた火が駒へ落ちて明るい波紋が広がる


func _init() -> void:
	hit = .20
	total = .72
	up = 130.0


func forms() -> Array:
	return [SandShape.of(card), SandForms.slab()]


func open() -> void:
	var hang := near(0, 100)
	for way: float in [-1.0, 1.0]:
		var stone := actor(
			56.0,
			hang + Vector2(way * 52.0, -6) * zoom,
			{"shape": forms()[1], "source": from, "turn": way * 0.6}
		)
		(
			stone
			. form(0.07)
			. at(0.05)
			. fly(hang + Vector2(way * 20.0, 0) * zoom, 0.07, SandActor.IN)
			. by(Vector2(way * 16.0, -6), 0.14, SandActor.OUT)
			. at(0.30)
			. crumble(0.24, Vector2.ZERO, 90.0)
		)
	var star := actor(66.0, hang)
	star.grow(0.3, 0.0).at(0.12).form(0.02).meanwhile().grow(1.1, 0.10, SandActor.OUT).crumble(
		0.16, Vector2.ZERO, 0.0
	)
	puff(
		hang,
		0.12,
		60,
		Vector2(0, 20),
		{
			"hue": [Color.WHITE, UiPalette.FUSE_SPARK, UiPalette.EMBER],
			"wild": Vector2(460, 320),
			"size": 3.0,
			"life": 0.36
		}
	)
	jet(
		hang,
		0.12,
		0.10,
		60,
		Vector2(0, 420),
		{
			"hue": fire(),
			"area": Vector2(6, 4),
			"wild": Vector2(50, 60),
			"floor": foot.y,
			"life": 0.3
		}
	)
