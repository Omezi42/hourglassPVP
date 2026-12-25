extends SandPlay
## バーターの効果(GameDesign.md 9章): 設置で、駒の頭上に砂のがま口が現れて口が開き、
## 金貨が3枚回りながら相手の駒へ飛んで反転させる。続いてがま口そのものが味方の駒へ投げ渡され、届いた駒の砂が入れ替わる


func _init() -> void:
	hit = .44
	total = .66
	up = 120.0


func forms() -> Array:
	return [SandShape.of(card), SandForms.coin()]


func open() -> void:
	var hang := near(0, 88)
	var purse := actor(88.0, hang, {"source": from})
	purse.form(0.12)
	if (
		style == CardEnums.EffectVisualStyle.SPIN
		and targets[0].distance_to(from) > 0.0
		and base(0).y * ahead() > foot.y * ahead() + 40.0 * zoom
	):
		(
			purse
			. at(0.12)
			. size(Vector2(1.12, 0.88), 0.05)
			. size(Vector2.ONE, 0.09, SandActor.OVER)
			. at(0.46)
			. crumble(0.20, Vector2.ZERO, 80.0)
		)
		for i in 3:
			var leave := 0.14 + 0.05 * i
			var coin := actor(
				30.0,
				hang + Vector2(0, -20) * zoom,
				{"shape": forms()[1], "hue": hues(UiPalette.GOLD)}
			)
			(
				coin
				. at(leave - 0.03)
				. form(0.04)
				. at(leave)
				. fly(over(0, 10.0 * i, 14.0 * (i - 1)), 0.20, SandActor.EVEN, 60.0)
				. meanwhile()
				. flap(3, 0.20, 0.15)
				. crumble(0.08)
			)
			tail(coin, leave, 0.20, 36, {"hue": hues(UiPalette.GOLD)})
		return
	(
		purse
		. at(0.14)
		. size(Vector2(1.1, 0.9), 0.05)
		. at(0.20)
		. fly(over(0, 0), 0.24, SandActor.SOFT, 70.0)
		. meanwhile()
		. turn(side_of(0) * TAU, 0.24, SandActor.EVEN)
		. crumble(0.10)
	)
	tail(purse, 0.20, 0.24, 90)
