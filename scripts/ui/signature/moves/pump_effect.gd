extends SandPlay
## ポンプの効果(GameDesign.md 9章): 落砂で、駒の頭上に砂の給油ノズルが現れて2度握られ、
## そのたびに相手の駒の砂が筋になってノズルへ吸い寄せられ、くすんだ波紋が縮んで、最後に一滴こぼれて駒へ落ちる


func _init() -> void:
	hit = .62
	total = .84
	up = 130.0


func forms() -> Array:
	return [
		SandForms.part(card, "nozzle", func(at: Vector2) -> bool: return at.x < 0.32),
		motif("drip", SandShape.COARSE)
	]


func open() -> void:
	var way := side_of(0)
	var hang := near(0, 84)
	var nozzle := actor(108.0, hang, {"shape": forms()[0], "source": from, "flip": way < 0.0})
	nozzle.form(0.14)
	var tip := hang + Vector2(way * 34.0, -34) * zoom
	for i in 2:
		var beat := 0.16 + 0.20 * i
		nozzle.at(beat).turn(-way * 0.18, 0.05, SandActor.OUT).turn(0.0, 0.12)
		flow(
			over(0, 0),
			tip,
			beat,
			0.26,
			150,
			50.0,
			{"area": Vector2(34, 40), "spread": Vector2(8, 8), "lag": 0.4, "size": 3.6}
		)
	nozzle.at(0.62).crumble(0.22, Vector2.ZERO, 80.0)
	var drop := actor(22.0, tip + Vector2(way * 6.0, 14) * zoom, {"shape": forms()[1]})
	drop.at(0.50).form(0.08).at(0.62).fly(near(0, 10), 0.14, SandActor.IN).crumble(0.06)
