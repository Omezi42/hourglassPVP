extends SandPlay
## ランスの登場(GameDesign.md 9章): 登場で、左の遠くから砂の槍が一直線に走って駒の前を突き抜け、
## 風の筋と轍を残して右へ消える(疾走と貫通の印)


func _init() -> void:
	hit = .30
	total = .88


func sound() -> int:
	return SoundBank.Sfx.SIG_LANCE


func open() -> void:
	var line_y := 62.0
	var lying := {"turn": -PI * 0.25, "flip": true, "source": near(-400, line_y)}
	var spear := actor(150.0, near(-330, line_y), lying)
	spear.at(0.02).form(0.14).at(0.16).fly(near(20, line_y), 0.14, SandActor.IN)
	spear.fly(near(330, line_y), 0.22, SandActor.OUT).at(0.46).crumble(0.24, Vector2(90, 0), 20.0)
	for high: float in [-16.0, 0.0, 16.0]:
		var wind := {
			"area": Vector2(10, 2), "wild": Vector2(20, 8), "life": 0.5, "fall": 0.0, "size": 2.6
		}
		trace(
			span(near(-260, line_y + high), near(250, line_y + high)),
			0.18,
			0.24,
			90,
			Vector2(-60, 0),
			wind
		)
	puff(near(0, line_y), 0.30, 60, Vector2(300, -40), {"wild": Vector2(260, 220), "size": 3.6})
	cue(0.32, _scrape)
	ripple(from, 116.0, 0.30)


## 穂先の風が砂の面をかすった跡。
func _scrape() -> void:
	var track := PackedVector2Array([near(-150, 0), near(0, -4), near(170, 0)])
	stage.traces.groove(stage.ground_at(from.y), track, zoom)
