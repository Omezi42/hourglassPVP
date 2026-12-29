extends SandPlay
## グリモアの効果(GameDesign.md 9章): 設置で、駒の頭上に厚い砂の魔導書が現れてページがばらばらとめく
## れ、墓地の砂術の数(上限6)だけ詠み文字が立ちのぼって1つの塊に重なり、相手の体力の溝へ落ちて砕ける


func _init() -> void:
	hit = .95
	total = 1.17
	up = 176.0


func sound() -> int:
	return SoundBank.Sfx.SIG_GRIMOIRE


func forms() -> Array:
	return [SandShape.of(card), motif("rune"), SandForms.disc(), SandForms.slip()]


func open() -> void:
	var hang := near(0, 84)
	var book := actor(98.0, hang, {"source": from})
	book.form(0.18).at(0.72).crumble(0.36, Vector2.ZERO, 80.0)
	for i in 5:
		var sheet := actor(
			74.0,
			hang + Vector2(-24, 0) * zoom,
			{
				"shape": forms()[3],
				"source": from,
				"pivot": Vector2(-0.34, 0),
				"hue": hues(UiPalette.VELLUM)
			}
		)
		(
			sheet
			. at(0.16 + 0.07 * i)
			. form(0.04)
			. meanwhile()
			. size(Vector2(0.05, 1.12), 0.07, SandActor.IN)
			. size(Vector2(-0.8, 1.0), 0.07, SandActor.OUT)
			. crumble(0.10, Vector2(-30, 0), 40.0)
		)
	var letters := clampi(grave_spells, 1, 6)
	var knot := near(0, 156)
	var ball := actor(26.0 + 5.0 * letters, knot, {"shape": forms()[2]})
	(
		ball
		. grow(0.3, 0.0)
		. at(0.40)
		. form(0.10)
		. meanwhile()
		. grow(1.0, 0.28, SandActor.OUT)
		. at(0.68)
		. by(Vector2(0, -12), 0.05)
		. fly(targets[0], 0.22, SandActor.IN, 10.0)
		. crumble(0.08)
	)
	tail(ball, 0.72, 0.23, 170, {"area": Vector2(14, 14), "size": 3.8})
	for i in letters:
		var aside := (i - (letters - 1) * 0.5) * 24.0
		var letter := actor(
			28.0, hang, {"shape": forms()[1], "hue": [Color.WHITE, colors[0], colors[1]]}
		)
		(
			letter
			. at(0.20 + 0.05 * i)
			. form(0.06)
			. meanwhile()
			. fly(near(aside, 134), 0.14, SandActor.OUT)
			. fly(knot, 0.10, SandActor.IN)
			. crumble(0.06)
		)
	puff(
		targets[0], 0.95, 80, Vector2(0, -40), {"wild": Vector2(720, 340), "size": 4.0, "life": 0.5}
	)
