extends SandPlay
## ルーンの効果(GameDesign.md 9章): 設置で、駒の頭上に砂のアンクがせり上がり、軸を中心に2度回って輝
## き、くすんだ尾を引いて対象へ飛んで押しつけられ、くすんだ波紋が縮む


func _init() -> void:
	hit = .62
	total = .84
	up = 87.0


func open() -> void:
	var sign := actor(88.0, near(0, 40), {"source": from})
	sign.form(0.14).meanwhile().fly(near(0, 90), 0.16, SandActor.OUT).at(0.14).flap(2, 0.24, 0.08)
	(
		sign
		. at(0.40)
		. fly(over(0, 40), 0.16, SandActor.IN)
		. at(0.56)
		. fly(over(0, 0), 0.06, SandActor.IN)
		. size(Vector2(1.2, 0.86), 0.04)
		. crumble(0.16)
	)
	tail(sign, 0.40, 0.20, 110, {"hue": hues(UiPalette.RUNE_VIOLET)})
	puff(near(0, 90), 0.28, 40, Vector2.ZERO, {"wild": Vector2(260, 220), "life": 0.3, "fall": 0.0})
