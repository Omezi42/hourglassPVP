extends SandPlay
## リピートの効果(GameDesign.md 9章): 駒から砂のレコード盤が飛び出し、このターンに返った駒それぞれの
## 足元へ滑り込んで寝たままひと回りし、砂の面へ馴染む


func _init() -> void:
	hit = .70
	total = .92


func open() -> void:
	for i in targets.size():
		var disc := actor(150.0, near(0, 10), {"source": from, "flat": 0.34, "alpha": 0.8})
		(
			disc
			. grow(0.4, 0.0)
			. form(0.14)
			. at(0.10)
			. fly(base(i), 0.26, SandActor.SOFT, 30.0)
			. meanwhile()
			. grow(1.0, 0.26)
		)
		disc.at(0.10).spin(TAU * 1.5, 0.60, SandActor.OUT).at(0.70).crumble(0.20, Vector2.ZERO, 0.0)
		tail(disc, 0.10, 0.26, 60, {"area": Vector2(30, 6)})
		trace(
			round_path(base(i), Vector2(66, 22), -PI * 0.5, 1.0),
			0.40,
			0.28,
			70,
			Vector2.ZERO,
			{"hue": [Color.WHITE, colors[0]], "wild": Vector2(16, 12), "fall": 0.0, "life": 0.22}
		)
