extends SandPlay
## 前借り(GameDesign.md 9章): 離した位置に砂の証文が現れて赤い判が押され、押した弾みで砂の硬貨が3枚
## 山なりに自分の体力の溝へ跳び、最後の1枚が届いて明るい波紋が広がる


func _init() -> void:
	hit = .58
	total = .80


func forms() -> Array:
	return [SandShape.of(card), SandForms.disc(), SandForms.coin()]


func open() -> void:
	var paper := actor(118.0, from)
	(
		paper
		. form(0.14)
		. at(0.22)
		. size(Vector2(1.06, 0.94), 0.03)
		. size(Vector2.ONE, 0.08, SandActor.OVER)
		. at(0.52)
		. crumble(0.28, Vector2.ZERO, 60.0)
	)
	var seal_at := from + Vector2(-22, 34) * zoom
	var stamp := actor(
		34.0,
		seal_at + Vector2(0, -60) * zoom,
		{"shape": forms()[1], "hue": hues(UiPalette.SEAL_WAX)}
	)
	stamp.at(0.08).form(0.08).at(0.16).fly(seal_at, 0.07, SandActor.IN).at(0.52).crumble(
		0.24, Vector2.ZERO, 60.0
	)
	puff(
		seal_at,
		0.23,
		24,
		Vector2(0, -20),
		{"hue": hues(UiPalette.SEAL_WAX), "wild": Vector2(200, 160)}
	)
	for i in 3:
		var leave := 0.24 + 0.05 * i
		var coin := actor(32.0, from, {"shape": forms()[2], "hue": hues(UiPalette.GOLD)})
		(
			coin
			. at(leave - 0.02)
			. form(0.04)
			. at(leave)
			. fly(over(0, 0, -30.0 + 30.0 * i), 0.24, SandActor.EVEN, 90.0)
			. meanwhile()
			. flap(3, 0.24, 0.15)
			. at(leave + 0.24)
			. crumble(0.08)
		)
		tail(coin, leave, 0.24, 40, {"hue": hues(UiPalette.GOLD)})
