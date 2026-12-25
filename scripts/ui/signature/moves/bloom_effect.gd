extends SandPlay
## ブルームの効果(GameDesign.md 9章): 余砂で、小山から砂の花がくるりと回って開き、
## 花びらが1枚離れて舞い、空いたくぼみへ降りたところでモートが現れる(1体ごと)


func _init() -> void:
	hit = .66
	total = .98
	up = 120.0


func forms() -> Array:
	return [SandShape.of(card), motif("moss", SandShape.COARSE)]


func open() -> void:
	var head := near(0, 24)
	var flower := actor(108.0, head, {"source": foot})
	flower.grow(0.12, 0.0).form(0.18).meanwhile().grow(1.0, 0.30, SandActor.OVER).meanwhile().spin(
		1.4, 0.34, SandActor.OUT
	)
	flower.at(0.52).crumble(0.34, Vector2.ZERO, 70.0)
	line(span(foot, head), 0.0, 0.12, 0.42, 50)
	var way := side_of(0)
	var petal := actor(
		48.0, head + Vector2(way * 34.0, -20) * zoom, {"shape": forms()[1], "source": head}
	)
	(
		petal
		. at(0.26)
		. form(0.10)
		. at(0.32)
		. fly(base(0), 0.34, SandActor.SOFT, 56.0)
		. meanwhile()
		. turn(way * 1.2, 0.12)
		. turn(way * -0.6, 0.12)
		. turn(way * 0.5, 0.10)
	)
	petal.at(0.66).crumble(0.10, Vector2.ZERO, 0.0)
	tail(petal, 0.34, 0.32, 46, {"size": 2.6})
