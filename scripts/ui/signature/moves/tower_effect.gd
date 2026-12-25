extends SandPlay
## タワーの効果(GameDesign.md 9章): 落砂で、駒の頭上に砂の塔が立って投石の腕が振り下ろされ、
## 石の塊が高い弧を描いて相手の体力の溝へ落ち、砂が大きく跳ねる


func _init() -> void:
	hit = .66
	total = .88
	up = 196.0


func sound() -> int:
	return SoundBank.Sfx.SIG_TOWER


func forms() -> Array:
	return [SandShape.of(card), SandForms.bar(0.12), SandForms.disc()]


func open() -> void:
	var way := side_of(0)
	var tower := actor(120.0, near(0, 60), {"pivot": Vector2(0, 0.5), "source": foot})
	tower.size(Vector2(1.0, 0.2), 0.0).form(0.14).meanwhile().size(Vector2.ONE, 0.20, SandActor.OUT)
	tower.at(0.36).shake(Vector2(5, 0), 2.0, 0.16).at(0.62).crumble(0.24, Vector2.ZERO, 100.0)
	var joint := near(0, 150)
	var arm := actor(
		92.0, joint, {"shape": forms()[1], "pivot": Vector2(0, 0.3), "turn": -way * 1.9}
	)
	(
		arm
		. at(0.08)
		. form(0.14)
		. at(0.22)
		. turn(-way * 2.3, 0.08)
		. turn(way * 0.55, 0.09, SandActor.IN)
		. at(0.58)
		. crumble(0.2)
	)
	var load := joint + Vector2.UP.rotated(-way * 2.3) * 72.0 * zoom
	var free := joint + Vector2.UP.rotated(way * 0.2) * 76.0 * zoom
	var rock := actor(44.0, load, {"shape": forms()[2], "source": foot})
	(
		rock
		. at(0.10)
		. form(0.14)
		. at(0.30)
		. fly(free, 0.08, SandActor.IN, 40.0)
		. fly(targets[0], 0.28, SandActor.EVEN, 34.0)
		. crumble(0.08)
	)
	rock.at(0.38).spin(way * 6.0, 0.28)
	tail(rock, 0.38, 0.28, 110, {"size": 3.6})
	puff(
		targets[0],
		0.66,
		90,
		Vector2(0, -200),
		{"area": Vector2(24, 8), "wild": Vector2(620, 260), "size": 4.4, "life": 0.6}
	)
