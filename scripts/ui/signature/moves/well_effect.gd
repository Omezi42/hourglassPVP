extends SandPlay
## ウェルの効果(GameDesign.md 9章): 落砂で、駒の足元に井戸の縁の輪が回って砂の桶が汲み上がり、
## 傾いた桶から砂が弧を描いて対象へ注がれて明るい波紋が広がる


func _init() -> void:
	hit = .64
	total = .96
	up = 150.0


func forms() -> Array:
	return [motif("bucket")]


func open() -> void:
	var way := side_of(0)
	var rim := whirl(180, foot, 7.0, Vector2(52, 56), 3.6)
	rim.form(0.14).at(0.46).crumble(0.24)
	var top := near(way * 10.0, 86)
	var pail := actor(72.0, foot, {"shape": forms()[0], "source": foot, "flip": way < 0.0})
	pail.at(0.04).form(0.12).meanwhile().fly(top, 0.26, SandActor.OUT).sway(0.12, 1.0, 0.10)
	pail.at(0.32).turn(way * 1.5, 0.12, SandActor.OVER).at(0.62).crumble(0.26, Vector2.ZERO, 70.0)
	line(span(near(way * 10.0, 116), near(way * 10.0, 176)), 0.04, 0.1, 0.32, 40, {"size": 2.6})
	flow(
		top + Vector2(way * 28.0, -4) * zoom,
		over(0, 40),
		0.38,
		0.26,
		190,
		40.0,
		{"area": Vector2(5, 5), "lag": 0.5, "size": 3.6}
	)
