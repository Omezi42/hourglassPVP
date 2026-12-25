extends SandPlay
## チャントの効果(GameDesign.md 9章): 砂術に応えて、駒の足元に砂の五芒星の陣が寝て灯り、
## 回りながら詠み文字を1つ浮かべて、文字が弧を描いて相手の体力の溝へ打ち当たる


func _init() -> void:
	hit = .45
	total = .67


func forms() -> Array:
	return [SandShape.of(card), motif("rune")]


func open() -> void:
	var circle := actor(190.0, foot, {"source": from, "flat": 0.34})
	circle.form(0.12).at(0.0).spin(1.6, 0.46, SandActor.OUT).at(0.42).crumble(
		0.24, Vector2(0, -30), -40.0
	)
	var letter := actor(
		50.0,
		foot,
		{"shape": forms()[1], "source": foot, "hue": [Color.WHITE, colors[0], colors[1]]}
	)
	(
		letter
		. at(0.05)
		. form(0.08)
		. meanwhile()
		. fly(near(0, 60), 0.14, SandActor.OUT)
		. at(0.20)
		. fly(targets[0], 0.25, SandActor.IN, 30.0)
		. meanwhile()
		. spin(TAU, 0.25)
		. crumble(0.06)
	)
	tail(letter, 0.20, 0.25, 100)
