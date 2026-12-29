extends SandPlay
## 予兆(GameDesign.md 9章): 離した位置に砂の猫が現れて尾を揺らし、山札から来た2枚の札が両脇に並ぶと
## 片方を前足で払い、残った1枚が自分の手札へ飛ぶ(払われた札は崩れて落ちる)


func _init() -> void:
	hit = .66
	total = .88


func forms() -> Array:
	return [SandShape.of(card), SandForms.slip()]


func open() -> void:
	var cat := actor(104.0, from, {"pivot": Vector2(0, 0.45)})
	(
		cat
		. form(0.14)
		. at(0.12)
		. sway(0.08, 2.0, 0.26)
		. at(0.42)
		. turn(-0.26, 0.06, SandActor.OUT)
		. turn(0.0, 0.12)
		. at(0.66)
		. crumble(0.22, Vector2.ZERO, 60.0)
	)
	for way: float in [-1.0, 1.0]:
		var side := from + Vector2(way * 92.0, 0) * zoom
		var slip := actor(74.0, deck(), {"shape": forms()[1]})
		(
			slip
			. at(0.04)
			. form(0.08)
			. at(0.10)
			. fly(side, 0.24, SandActor.OUT, 40.0)
			. at(0.18)
			. size(Vector2(0.06, 1.0), 0.08)
			. size(Vector2.ONE, 0.08)
		)
		if way > 0.0:
			(
				slip
				. at(0.44)
				. fly(hand(), 0.22, SandActor.SOFT, 40.0)
				. meanwhile()
				. grow(0.6, 0.22)
				. crumble(0.10)
			)
			tail(slip, 0.44, 0.22, 60)
		else:
			(
				slip
				. at(0.46)
				. turn(-0.9, 0.16, SandActor.OUT)
				. meanwhile()
				. by(Vector2(-30, 26), 0.16)
				. at(0.50)
				. crumble(0.24, Vector2(-60, 0), 90.0)
			)
