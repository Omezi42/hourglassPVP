extends SandPlay
## デュエリストの効果(GameDesign.md 9章): 攻撃で相手を砕くたび、駒の頭上に砂の刀がまっすぐ立てられて
## 礼をし、斜めに払って血振りすると、足元の砂が巻き上がって明るい波紋が広がる


func _init() -> void:
	hit = .42
	total = .64
	up = 90.0


func open() -> void:
	var sword := actor(
		116.0, near(0, 60), {"source": from, "pivot": Vector2(-0.40, 0.42), "turn": -PI * 0.25}
	)
	(
		sword
		. form(0.12)
		. at(0.08)
		. by(Vector2(0, 14), 0.10, SandActor.OUT)
		. at(0.26)
		. turn(PI * 0.42, 0.10, SandActor.IN)
		. at(0.44)
		. crumble(0.20, Vector2(40, 0), 60.0)
	)
	var sweep_path := func(k: float) -> Vector2:
		return near(0, 74) + Vector2.from_angle(lerpf(-PI * 0.5, PI * 0.16, k)) * 104.0 * zoom
	trace(
		sweep_path,
		0.27,
		0.09,
		110,
		Vector2(60, 40),
		{
			"hue": [Color.WHITE, colors[0]],
			"area": Vector2(5, 5),
			"wild": Vector2(40, 40),
			"fall": 0.1,
			"life": 0.26
		}
	)
	jet(
		foot,
		0.32,
		0.14,
		130,
		Vector2(0, -300),
		{"area": Vector2(44, 5), "wild": Vector2(40, 90), "fall": 0.4, "life": 0.4, "size": 3.6}
	)
