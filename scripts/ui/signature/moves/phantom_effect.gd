extends SandPlay
## ファントムの効果(GameDesign.md 9章): 設置で、駒の頭上に砂の山高帽が現れて逆さに返り、
## 相手の手札から来た札を中へ受け、ひと振りすると札が飛び出して自分の手札へ入る


func _init() -> void:
	hit = .70
	total = .92
	up = 112.0


func forms() -> Array:
	return [SandShape.of(card), SandForms.slip()]


func open() -> void:
	var hang := near(0, 90)
	var hat := actor(100.0, hang, {"source": from})
	(
		hat
		. form(0.14)
		. at(0.12)
		. turn(PI, 0.14, SandActor.OVER)
		. at(0.38)
		. size(Vector2(1.08, 0.90), 0.04)
		. size(Vector2.ONE, 0.06)
		. sway(0.22, 1.0, 0.08)
		. at(0.70)
		. crumble(0.22, Vector2.ZERO, 80.0)
	)
	var goal := hand(foe())
	var slip := actor(62.0, goal, {"shape": forms()[1]})
	(
		slip
		. at(0.10)
		. form(0.08)
		. at(0.16)
		. fly(hang + Vector2(0, -50) * zoom, 0.17, SandActor.SOFT, 20.0)
		. fly(hang, 0.05, SandActor.IN)
		. crumble(0.03, Vector2.ZERO, 0.0)
	)
	tail(slip, 0.16, 0.17, 60)
	puff(hang + Vector2(0, -40) * zoom, 0.50, 40, Vector2(0, -160), {"wild": Vector2(240, 120)})
	var copy := actor(66.0, hang + Vector2(0, -30) * zoom, {"shape": forms()[1]})
	(
		copy
		. at(0.47)
		. form(0.04)
		. at(0.50)
		. fly(hand(), 0.20, SandActor.SOFT, 90.0)
		. meanwhile()
		. spin(TAU, 0.20)
		. crumble(0.10)
	)
	tail(copy, 0.50, 0.20, 70)
