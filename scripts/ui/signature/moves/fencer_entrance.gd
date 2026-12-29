extends SandPlay
## フェンサーの登場(GameDesign.md 9章): 登場で、立ち上がった駒の脇から砂の剣士が鋭く踏み込んで突き、
## 剣先から砂が一筋に走って、引き戻しながら消える


func _init() -> void:
	hit = .30
	total = .86


func sound() -> int:
	return SoundBank.Sfx.SIG_FENCER


func open() -> void:
	var start := near(-70, 74)
	var man := actor(124.0, start, {"source": near(-40, 60)})
	(
		man
		. at(0.26)
		. form(0.12)
		. at(0.36)
		. by(Vector2(-14, 0), 0.08, SandActor.OUT)
		. by(Vector2(108, 0), 0.09, SandActor.IN)
		. at(0.56)
		. by(Vector2(-26, 0), 0.16, SandActor.OUT)
		. at(0.64)
		. crumble(0.20, Vector2(-40, 0), 50.0)
	)
	tail(man, 0.44, 0.10, 110, {"area": Vector2(20, 40), "wild": Vector2(30, 30)})
	var tip := near(94, 82)
	trace(
		span(tip, tip + Vector2(110, 0) * zoom),
		0.50,
		0.10,
		90,
		Vector2(160, 0),
		{
			"hue": [Color.WHITE, UiPalette.STEEL],
			"area": Vector2(3, 2),
			"wild": Vector2(60, 16),
			"fall": 0.0,
			"life": 0.22
		}
	)
	puff(
		near(20, 2),
		0.52,
		40,
		Vector2(120, -90),
		{
			"hue": dust(from),
			"area": Vector2(20, 4),
			"wild": Vector2(140, 60),
			"floor": from.y + 5.0,
			"size": 3.8
		}
	)
