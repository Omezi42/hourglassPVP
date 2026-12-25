extends SandPlay
## ヤヌスの効果(GameDesign.md 9章): 設置で、駒の頭上に砂の泣き顔と笑い顔の面が並んで左右に分かれ、
## それぞれ両者の体力の溝へ飛び、溝の砂が逆向きに行き交って入れ替わり、波紋が回る


func _init() -> void:
	hit = .64
	total = .86
	up = 100.0


func sound() -> int:
	return SoundBank.Sfx.SIG_JANUS


func forms() -> Array:
	return [SandForms.half(card, -1.0), SandForms.half(card, 1.0)]


func open() -> void:
	var hang := near(0, 86)
	for i in 2:
		var way := -1.0 if i == 0 else 1.0
		var face := actor(
			112.0,
			hang,
			{
				"shape": forms()[i],
				"source": from,
				"hue": hues(UiPalette.GOLD) if i == 0 else hues(UiPalette.STEEL)
			}
		)
		face.form(0.14).at(0.14).by(Vector2(way * 34.0, 0), 0.10, SandActor.OUT).meanwhile().turn(
			way * 0.2, 0.10
		)
		var goal := gauge(owner if i == 0 else foe())
		face.at(0.28).fly(goal, 0.24, SandActor.SOFT, 40.0).meanwhile().grow(0.6, 0.24).crumble(
			0.10
		)
		tail(
			face,
			0.28,
			0.24,
			110,
			{"hue": hues(UiPalette.GOLD) if i == 0 else hues(UiPalette.STEEL)}
		)
	var ends := [gauge(owner), gauge(foe())]
	for i in 2:
		flow(
			ends[i],
			ends[1 - i],
			0.30,
			0.38,
			230,
			30.0 * (1 - 2 * i),
			{
				"hue": hues(UiPalette.GOLD) if i == 0 else hues(UiPalette.STEEL),
				"area": Vector2(26, 6),
				"spread": Vector2(26, 6),
				"lag": 0.4,
				"size": 3.8
			}
		)


func gauge(side: int) -> Vector2:
	var bar: MatchInfoBand = host.get_parent().bar_for(side)
	return bar.get_transform() * bar.hp_bar_rect().get_center()
