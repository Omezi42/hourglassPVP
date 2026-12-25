extends SandPlay
## ロックの登場(GameDesign.md 9章): 登場で、駒の正面に砂の南京錠が現れ、浮いていた掛け金が落ちてカチ
## リと噛み合い、錠が小さく弾んでから崩れる


func _init() -> void:
	hit = .30
	total = .84


func sound() -> int:
	return SoundBank.Sfx.SIG_LOCK


func forms() -> Array:
	return [
		SandForms.part(card, "shackle", func(at: Vector2) -> bool: return at.y < -0.08),
		SandForms.part(card, "case", func(at: Vector2) -> bool: return at.y >= -0.08)
	]


func open() -> void:
	var middle := near(0, 74)
	var case := actor(118.0, middle, {"shape": forms()[1], "source": near(0, 0)})
	var bow := actor(118.0, near(0, 106), {"shape": forms()[0], "source": near(0, 150)})
	case.at(0.04).form(0.20)
	bow.at(0.10).form(0.18).at(0.30).fly(middle, 0.10, SandActor.IN)
	for each: SandActor in [case, bow]:
		each.at(0.40).shake(Vector2(0, 7), 1.5, 0.16).at(0.60).crumble(0.24, Vector2.ZERO, 90.0)
	for way: float in [-1.0, 1.0]:
		puff(near(way * 34.0, 86), 0.40, 22, Vector2(way * 240.0, -60), {"size": 3.4, "life": 0.3})
	ripple(from, 112.0, 0.40)
