extends SandPlay
## カリヨンの登場(GameDesign.md 9章): 登場で高くから重く落ちて砂丘が揺れ、駒の頭上に並んだ七つの砂の
## 鐘が、左の大きな鐘から右の小さな鐘へ順に振れて鳴り、鳴るたびに小さな音の輪が広がる


func _init() -> void:
	hit = .36
	total = 1.14


func sound() -> int:
	return SoundBank.Sfx.SIG_CARILLON


func heavy_land() -> bool:
	return true


func forms() -> Array:
	return [motif("last_hour", SandShape.COARSE), SandForms.hoop(0.05)]


func open() -> void:
	puff(
		from,
		0.36,
		110,
		Vector2(0, -210),
		{
			"hue": dust(from),
			"area": Vector2(46, 4),
			"wild": Vector2(620, 160),
			"floor": from.y + 6.0,
			"size": 4.2,
			"life": 0.55
		}
	)
	ripple(from, 170.0, 0.36)
	for i in 7:
		var top := near(-108.0 + 36.0 * i, 222.0 - 6.0 * absf(i - 3.0))
		var bell := actor(
			46.0 - 3.4 * i,
			top,
			{"shape": forms()[0], "source": top + Vector2(0, 40) * zoom, "pivot": Vector2(0, -0.46)}
		)
		var beat := 0.50 + 0.065 * i
		bell.at(0.36 + 0.02 * i).form(0.12).at(beat).sway(0.6, 1.5, 0.24).at(0.96).crumble(
			0.18, Vector2.ZERO, 90.0
		)
		var wave := actor(58.0 - 4.0 * i, top + Vector2(0, 30) * zoom, {"shape": forms()[1]})
		(
			wave
			. grow(0.4, 0.0)
			. at(beat + 0.02)
			. form(0.02)
			. meanwhile()
			. grow(1.0, 0.12, SandActor.OUT)
			. crumble(0.08, Vector2.ZERO, 0.0)
		)
