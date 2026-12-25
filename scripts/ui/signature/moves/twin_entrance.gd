extends SandPlay
## ツインの登場(GameDesign.md 9章): 登場で、駒の左右に同じ器の形の砂が立ち、順に駒へ重なって溶けこみ
## 、重なるたびに波紋が走る(2回攻撃の印)


func _init() -> void:
	hit = .30
	total = .93


func sound() -> int:
	return SoundBank.Sfx.SIG_TWIN


func open() -> void:
	var shape := SandForms.vessel(card)
	for i in 2:
		var way := -1.0 if i == 0 else 1.0
		var spot := near(way * 104.0, 80)
		var meet := 0.42 + 0.16 * i
		var other := actor(
			160.0, spot, {"shape": shape, "source": near(way * 104.0, 4), "alpha": 0.75}
		)
		other.at(0.06).form(0.24).at(meet - 0.14).fly(near(0, 80), 0.14, SandActor.IN)
		other.crumble(0.2, Vector2(way * -36.0, 0), 20.0)
		tail(other, meet - 0.14, 0.14, 60, {"area": Vector2(20, 60)})
		ripple(from, 104.0 + 34.0 * i, meet)
		puff(
			near(0, 40),
			meet,
			34,
			Vector2(way * -180.0, -80),
			{"area": Vector2(20, 40), "wild": Vector2(200, 160)}
		)


## 器の絵は頼んでから出来上がるため、粒を拾うのはその後へ回す。
func prepare() -> void:
	SandForms.vessel_picture(card)
	StillBaker.later(SandForms.vessel.bind(card))
