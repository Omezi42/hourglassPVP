extends SandPlay
## ヴィジルの効果(GameDesign.md 9章): 味方が砕けるたび、駒の頭上に砂のろうそくが灯り、
## 炎が揺れて芯を離れ、火の粉の尾を引いて相手の体力の溝へ飛ぶ


func _init() -> void:
	hit = .60
	total = .82
	up = 160.0


func forms() -> Array:
	return [
		SandForms.part(card, "wax", func(at: Vector2) -> bool: return at.y >= -0.12),
		SandForms.part(card, "flame", func(at: Vector2) -> bool: return at.y < -0.12)
	]


func open() -> void:
	var hang := near(0, 92)
	var wax := actor(108.0, hang, {"shape": forms()[0], "source": from, "hue": hues(UiPalette.WAX)})
	wax.form(0.16).at(0.50).crumble(0.30, Vector2.ZERO, 80.0)
	var tip := hang + Vector2(0, -36) * zoom
	var flame := actor(
		108.0, tip, {"shape": forms()[1], "source": from, "hue": fire(), "pivot": Vector2(0, -0.33)}
	)
	(
		flame
		. at(0.06)
		. form(0.10)
		. at(0.14)
		. size(Vector2(0.8, 1.25), 0.08)
		. size(Vector2(1.1, 0.9), 0.08)
		. size(Vector2.ONE, 0.06)
	)
	flame.at(0.34).fly(targets[0], 0.26, SandActor.IN, 20.0).crumble(0.06)
	tail(flame, 0.34, 0.26, 150, {"hue": fire(), "area": Vector2(9, 9), "size": 3.6})
	jet(
		tip,
		0.12,
		0.22,
		30,
		Vector2(0, -100),
		{"hue": fire(), "wild": Vector2(50, 50), "fall": 0.0, "life": 0.3}
	)
