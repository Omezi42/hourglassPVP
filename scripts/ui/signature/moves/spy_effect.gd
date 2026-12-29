extends SandPlay
## スパイの効果(GameDesign.md 9章): 設置で、相手の山札から札が1枚引き出されて砂の封筒へ吸い込まれ、
## 封筒の口が開いて中をあらためてから、札がもとの山札へ戻る


func _init() -> void:
	hit = .58
	total = .80
	up = 100.0


func forms() -> Array:
	return [SandShape.of(card), SandForms.slip()]


func open() -> void:
	var hang := near(0, 86)
	var target := deck(foe())
	var letter := actor(96.0, hang, {"source": from, "pivot": Vector2(0, 0.4)})
	(
		letter
		. form(0.14)
		. at(0.30)
		. size(Vector2(1.08, 0.88), 0.04)
		. size(Vector2.ONE, 0.10, SandActor.OVER)
		. at(0.60)
		. crumble(0.20, Vector2.ZERO, 80.0)
	)
	var slip := actor(62.0, target, {"shape": forms()[1]})
	(
		slip
		. at(0.02)
		. form(0.08)
		. at(0.08)
		. fly(hang + Vector2(0, -30) * zoom, 0.22, SandActor.SOFT, 30.0)
		. at(0.32)
		. size(Vector2(1.14, 1.14), 0.05)
		. size(Vector2.ONE, 0.05)
		. at(0.44)
		. fly(target, 0.16, SandActor.IN, 30.0)
		. crumble(0.10)
	)
	tail(slip, 0.08, 0.22, 60)
	tail(slip, 0.44, 0.16, 60)
