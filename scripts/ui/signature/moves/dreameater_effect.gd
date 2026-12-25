extends SandPlay
## ドリームイーターの効果(GameDesign.md 9章): 設置で、駒の頭上に砂の獏が現れて鼻を上げ、
## 相手の手札から浮かんだ札を1枚吸い寄せて食べ、砂に戻った札が相手の山札へ流れて戻る


func _init() -> void:
	hit = .52
	total = .74
	up = 142.0


func forms() -> Array:
	return [SandShape.of(card), SandForms.slip()]


func open() -> void:
	var hang := near(0, 86)
	var goal := hand(foe())
	var baku := actor(108.0, hang, {"source": from, "pivot": Vector2(0, 0.4)})
	(
		baku
		. form(0.14)
		. at(0.10)
		. turn(-0.12, 0.10)
		. turn(0.0, 0.10)
		. at(0.30)
		. size(Vector2(1.10, 0.92), 0.04)
		. size(Vector2.ONE, 0.08, SandActor.OVER)
		. at(0.52)
		. crumble(0.22, Vector2.ZERO, 80.0)
	)
	var slip := actor(62.0, goal, {"shape": forms()[1]})
	(
		slip
		. at(0.02)
		. form(0.08)
		. at(0.08)
		. fly(hang + Vector2(40, 10) * zoom, 0.22, SandActor.IN, 20.0)
		. meanwhile()
		. sway(0.3, 2.0, 0.22)
		. at(0.20)
		. grow(0.4, 0.10)
		. crumble(0.04, Vector2.ZERO, 0.0)
	)
	tail(slip, 0.08, 0.22, 90)
	flow(
		hang,
		deck(foe()),
		0.30,
		0.24,
		170,
		30.0,
		{"area": Vector2(24, 20), "spread": Vector2(20, 8), "lag": 0.35, "size": 3.6}
	)
