extends SandPlay
## グリムの効果(GameDesign.md 9章): 被弾で、駒の頭上に砂のランタンが灯って3度またたき、
## 最後の光が細い針になって相手の体力の溝へ走る


func _init() -> void:
	hit = .58
	total = .80
	up = 160.0


func forms() -> Array:
	return [SandShape.of(card), SandForms.thorn(0.16)]


func open() -> void:
	var hang := near(0, 92)
	var lamp := actor(100.0, hang, {"source": from, "pivot": Vector2(0, -0.45)})
	(
		lamp
		. at(0.0)
		. by(Vector2(0, -45), 0.0)
		. form(0.16)
		. at(0.14)
		. sway(0.22, 1.5, 0.30)
		. at(0.52)
		. crumble(0.26, Vector2.ZERO, 70.0)
	)
	for i in 3:
		var flash := 0.14 + 0.10 * i
		puff(
			hang,
			flash,
			26 + 14 * i,
			Vector2(0, -20),
			{
				"hue": [Color.WHITE, UiPalette.FUSE_SPARK],
				"area": Vector2(10, 12),
				"wild": Vector2(240, 240) * (0.6 + 0.3 * i),
				"fall": 0.1,
				"life": 0.2
			}
		)
	var aim := (targets[0] - hang).angle() + PI * 0.5
	var needle := actor(58.0, hang, {"shape": forms()[1], "turn": aim})
	needle.at(0.34).form(0.05).at(0.40).fly(targets[0], 0.18, SandActor.IN).crumble(0.08)
	tail(needle, 0.40, 0.18, 80, {"area": Vector2(4, 4)})
