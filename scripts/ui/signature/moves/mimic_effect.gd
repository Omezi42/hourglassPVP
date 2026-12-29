extends SandPlay
## ミミックの効果(GameDesign.md 9章): 設置で、駒の頭上に砂の宝箱が現れて2度ぱくついてから相手の駒へ
## 跳びかかり、かじり取った砂を引いて戻り、駒がその姿に変わって波紋が回る


func _init() -> void:
	hit = .62
	total = .84
	up = 108.0


func open() -> void:
	var hang := near(0, 86)
	var way := side_of(0)
	var chest := actor(94.0, hang, {"source": from, "flip": way < 0.0, "pivot": Vector2(0, 0.4)})
	chest.form(0.14)
	for i in 2:
		chest.at(0.13 + 0.08 * i).size(Vector2(0.94, 1.16), 0.04, SandActor.OUT).size(
			Vector2(1.06, 0.88), 0.03, SandActor.IN
		)
	(
		chest
		. size(Vector2.ONE, 0.03)
		. at(0.30)
		. fly(over(0, -20), 0.14, SandActor.IN, 40.0)
		. size(Vector2(1.16, 0.76), 0.04)
		. size(Vector2.ONE, 0.05)
		. at(0.52)
		. fly(hang, 0.18, SandActor.SOFT, 40.0)
		. crumble(0.14, Vector2.ZERO, 80.0)
	)
	puff(over(0, 0), 0.44, 60, Vector2(-way * 120.0, -120), {"wild": Vector2(280, 200)})
	flow(
		over(0, 0),
		from,
		0.46,
		0.30,
		230,
		60.0,
		{"area": Vector2(34, 40), "spread": Vector2(30, 34), "lag": 0.4, "size": 3.8}
	)
