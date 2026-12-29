extends SandPlay
## グレインの登場(GameDesign.md 9章): 登場で、駒の頭上から砂粒が3粒ぽつぽつと順に落ち、
## 足元で小さく跳ねるたびに砂煙と小さな波紋が立つ(ひと粒ずつの小ささ)


func _init() -> void:
	hit = .30
	total = 1.14


func sound() -> int:
	return SoundBank.Sfx.SIG_GRAIN


func forms() -> Array:
	return [SandForms.disc()]


func open() -> void:
	var places: Array[float] = [-34.0, 30.0, 4.0]
	for i in places.size():
		var born := 0.08 + 0.20 * i
		var spot := near(places[i], 0) + Vector2(0, 6) * zoom
		var one := actor(
			19.0, near(places[i], 200), {"shape": forms()[0], "source": near(places[i], 214)}
		)
		one.at(born).form(0.08).at(born + 0.06).fly(spot, 0.18, SandActor.IN)
		one.by(Vector2(signf(places[i]) * 22.0, 0), 0.20, SandActor.EVEN, 24.0).crumble(
			0.14, Vector2.ZERO, 6.0
		)
		tail(one, born + 0.06, 0.18, 26, {"area": Vector2(4, 4), "size": 2.4})
		puff(
			spot,
			born + 0.24,
			22,
			Vector2(0, -90),
			{"hue": dust(from), "floor": spot.y + 3.0, "wild": Vector2(170, 90)}
		)
		ripple(spot, 46.0, born + 0.24)
