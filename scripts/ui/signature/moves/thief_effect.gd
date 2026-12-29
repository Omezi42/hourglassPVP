extends SandPlay
## シーフの効果(GameDesign.md 9章): 設置で、砂の泥棒が駒から相手の手札へ忍び足で寄り、
## 札を1枚抱えて駆け戻って、自分の手札へ札を放り込む


func _init() -> void:
	hit = .72
	total = .94


func forms() -> Array:
	return [SandShape.of(card), SandForms.slip()]


func open() -> void:
	var goal := hand(foe())
	var mine := near(0, 40)
	var man := actor(88.0, mine, {"source": from})
	(
		man
		. form(0.12)
		. at(0.08)
		. fly(goal, 0.26, SandActor.SOFT, 10.0)
		. meanwhile()
		. sway(0.16, 3.0, 0.26)
		. at(0.38)
		. fly(mine, 0.18, SandActor.IN, 30.0)
		. meanwhile()
		. sway(0.12, 3.0, 0.18)
		. at(0.62)
		. crumble(0.22, Vector2.ZERO, 60.0)
	)
	tail(man, 0.08, 0.26, 90, {"area": Vector2(20, 16)})
	tail(man, 0.38, 0.18, 130, {"area": Vector2(20, 16)})
	var slip := actor(62.0, goal, {"shape": forms()[1]})
	(
		slip
		. at(0.28)
		. form(0.08)
		. at(0.38)
		. fly(mine + Vector2(30, 10) * zoom, 0.18, SandActor.IN, 30.0)
		. at(0.56)
		. fly(hand(), 0.16, SandActor.SOFT, 40.0)
		. crumble(0.10)
	)
	tail(slip, 0.56, 0.16, 50)
