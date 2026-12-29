extends SandPlay
## トレイターの効果(GameDesign.md 9章): 設置で、駒の頭上に砂の木馬が現れて跳ねながら相手の駒へ転がり
## 込み、腹が割れて砂があふれ、相手の駒と自分の駒の両方が寝返って波紋が回る


func _init() -> void:
	hit = .74
	total = .96
	up = 96.0


func open() -> void:
	var goal := over(0, 10)
	for i in targets.size():
		if targets[i].distance_to(from) > goal.distance_to(from):
			goal = over(i, 10)
	var way := 1.0 if goal.x >= from.x else -1.0
	var horse := actor(
		104.0, near(0, 80), {"source": from, "flip": way > 0.0, "pivot": Vector2(0, 0.3)}
	)
	horse.form(0.16).at(0.14)
	var start := near(0, 80)
	for i in 3:
		horse.fly(start.lerp(goal, (i + 1) / 3.0), 0.15, SandActor.EVEN, 34.0).meanwhile().turn(
			0.12 if i % 2 == 0 else -0.12, 0.15
		)
	tail(horse, 0.14, 0.45, 160, {"hue": hues(UiPalette.OAK), "area": Vector2(24, 8), "fall": 0.6})
	horse.at(0.60).size(Vector2(1.12, 0.88), 0.05).size(Vector2(0.95, 1.08), 0.06).at(0.72).crumble(
		0.20, Vector2.ZERO, 70.0
	)
	flow(
		goal,
		from,
		0.60,
		0.26,
		200,
		60.0,
		{"area": Vector2(30, 24), "spread": Vector2(28, 24), "lag": 0.3, "size": 3.8}
	)
