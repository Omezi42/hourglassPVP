extends SandPlay
## シェルの効果(GameDesign.md 9章): 余砂で、小山から砂の巻貝がころころ転がり出て空いたくぼみで止まり
## 、口から砂がこぼれてモートが現れる


func _init() -> void:
	hit = .58
	total = .90


func open() -> void:
	var way := side_of(0)
	var up_a_bit := Vector2(0, -30) * zoom
	var shell := actor(76.0, foot + up_a_bit, {"source": foot, "flip": way < 0.0})
	var stop := base(0) + up_a_bit
	shell.form(0.16).at(0.12).fly(stop, 0.34, SandActor.SOFT, 8.0).meanwhile().spin(
		way * TAU * 1.5, 0.34, SandActor.SOFT
	)
	shell.sway(0.3, 1.0, 0.14).at(0.60).crumble(0.24, Vector2.ZERO, 40.0)
	var kick := {
		"hue": dust(foot),
		"area": Vector2(12, 3),
		"wild": Vector2(90, 70),
		"floor": foot.y + 5.0,
		"life": 0.4
	}
	trace(span(foot, base(0)), 0.12, 0.34, 120, Vector2(way * -60.0, -90), kick)
	jet(
		stop + Vector2(way * 24.0, 6) * zoom,
		0.46,
		0.14,
		70,
		Vector2(way * 40.0, 60),
		{"floor": base(0).y + 4.0}
	)
	cue(0.4, _rut)


func _rut() -> void:
	stage.traces.groove(
		stage.ground_at(foot.y),
		PackedVector2Array([foot, foot.lerp(base(0), 0.5), base(0)]),
		zoom * 0.6
	)
