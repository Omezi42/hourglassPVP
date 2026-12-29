extends SandPlay
## 砂礫の雨(GameDesign.md 9章): 1回ごとに、対象の真上から砂の小石が斜めにばらばらと降り、
## 当たった所と足元で跳ねる


func _init() -> void:
	hit = .34
	total = .56


func open() -> void:
	for i in 8:
		var aside := -46.0 + 13.0 * ((i * 5) % 8)
		var leave := 0.02 + 0.022 * i
		var stone := actor(
			11.0 + 3.0 * (i % 4), over(0, 124, aside + 40.0), {"shape": SandForms.disc()}
		)
		var goal := over(0, 30 - 14 * (i % 4), aside)
		(
			stone
			. at(leave)
			. form(0.03)
			. at(leave)
			. fly(goal, 0.17, SandActor.IN)
			. by(Vector2(-14 + 4 * i, -16), 0.06, SandActor.OUT)
			. by(Vector2(-6 + 2 * i, 60), 0.12, SandActor.IN)
			. crumble(0.04)
		)
		tail(stone, leave, 0.17, 14, {"area": Vector2(2, 2), "size": 2.4, "life": 0.16})
		puff(
			goal,
			leave + 0.17,
			12,
			Vector2(0, -150),
			{"wild": Vector2(200, 100), "floor": base(0).y + 4.0}
		)
