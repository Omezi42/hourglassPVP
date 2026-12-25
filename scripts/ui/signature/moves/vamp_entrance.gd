extends SandPlay
## ヴァンプの登場(GameDesign.md 9章): 登場で、駒の頭上へ砂が寄ってコウモリが2匹生まれ、
## 羽ばたきながら左右へ弧を描いて飛び去り、赤い砂を落としていく(吸命の印)


func _init() -> void:
	hit = .30
	total = 1.11
	up = 204.0


func sound() -> int:
	return SoundBank.Sfx.SIG_VAMP


func forms() -> Array:
	return [SandShape.of(card, SandShape.COARSE)]


func open() -> void:
	for way: float in [-1.0, 1.0]:
		var bat := actor(66.0, near(way * 14.0, 150), {"shape": forms()[0], "source": near(0, 60)})
		bat.at(0.20).form(0.16).at(0.30).turn(way * -0.35, 0.12)
		bat.at(0.32).by(Vector2(way * 84.0, -34), 0.26, SandActor.SOFT, 10.0)
		bat.by(Vector2(way * 120.0, 34), 0.34, SandActor.IN)
		bat.at(0.24).flap(6, 0.68, 0.46).at(0.84).crumble(0.2, Vector2(way * 40.0, 0), 30.0)
		tail(bat, 0.32, 0.56, 70, {"wild": Vector2(30, 40), "fall": 0.5, "life": 0.42})
	ripple(from, 118.0, 0.30)
