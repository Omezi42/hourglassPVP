extends SandPlay
## プレゼント(GameDesign.md 9章): 離した位置で砂の贈り物の箱が揺れて蓋の砂が跳ね、
## 中から札が1枚自分の山札へ飛ぶ(ドロー)。続いて閉じた箱が弧を描いて相手の名札へ飛び、届いたところでリボンの砂が弾け
## る


func _init() -> void:
	hit = .58
	total = .80


func forms() -> Array:
	return [SandForms.part(card, "box", func(at: Vector2) -> bool: return at.y < 0.12)]


func open() -> void:
	var box := actor(
		150.0,
		from + Vector2(0, 30) * zoom,
		{"shape": forms()[0], "source": from, "pivot": Vector2(0, -0.1)}
	)
	box.form(0.12).at(0.10).sway(0.16, 2.0, 0.14)
	if style == CardEnums.EffectVisualStyle.PULSE:
		(
			box
			. at(0.26)
			. size(Vector2(1.14, 0.84), 0.04, SandActor.IN)
			. size(Vector2.ONE, 0.10, SandActor.OVER)
			. at(0.52)
			. crumble(0.26, Vector2.ZERO, 80.0)
		)
		puff(
			from + Vector2(0, -16) * zoom,
			0.30,
			60,
			Vector2(0, -260),
			{"area": Vector2(24, 5), "wild": Vector2(240, 140)}
		)
		deal(from + Vector2(0, -30) * zoom, 0.32, 0.26)
		return
	(
		box
		. at(0.24)
		. fly(targets[0], 0.34, SandActor.SOFT, 90.0)
		. meanwhile()
		. grow(0.6, 0.34)
		. meanwhile()
		. turn(side_of(0) * 0.5, 0.34)
		. crumble(0.10)
	)
	tail(box, 0.24, 0.34, 120)
	puff(
		targets[0],
		0.58,
		60,
		Vector2(0, -60),
		{"hue": hues(UiPalette.SIGNAL_RED), "wild": Vector2(360, 260)}
	)
