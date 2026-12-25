extends SandPlay
## スパイクの効果(GameDesign.md 9章): 被弾で、駒の周りから砂の鋭い棘が3本突き出し、
## いちばん長い1本が抜けて相手の体力の溝へ飛んで突き刺さる


func _init() -> void:
	hit = .48
	total = .70
	up = 130.0


func forms() -> Array:
	return [SandForms.thorn()]


func open() -> void:
	var goal := (targets[0] - from).angle() + PI * 0.5
	var angles: Array[float] = [goal - 0.85, goal + 0.85, goal]
	for i in angles.size():
		var way := Vector2.UP.rotated(angles[i])
		var seat := from + way * 40.0 * zoom
		var thorn := actor(
			92.0 if i == 2 else 64.0,
			seat,
			{"shape": forms()[0], "turn": angles[i], "source": from, "pivot": Vector2(0, 0.3)}
		)
		thorn.size(Vector2(1, 0.1), 0.0).at(0.03 * i).form(0.08).meanwhile().size(
			Vector2.ONE, 0.12, SandActor.OVER
		)
		puff(seat, 0.03 * i, 14, way * 220.0)
		if i < 2:
			thorn.at(0.42).crumble(0.22, Vector2.ZERO, 60.0)
			continue
		thorn.at(0.22).fly(seat - way * 12.0 * zoom, 0.08, SandActor.OUT).fly(
			targets[0] - way * 34.0 * zoom, 0.18, SandActor.IN
		)
		thorn.at(0.48).sway(0.09, 3.0, 0.12).at(0.56).crumble(0.14, Vector2.ZERO, 60.0)
		tail(thorn, 0.30, 0.18, 80)
