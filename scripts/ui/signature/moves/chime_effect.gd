extends SandPlay
## チャイムの効果(GameDesign.md 9章): 反転で、駒の頭上に砂の呼び鈴が現れ、上のつまみが2度押されて音
## の輪が鳴り、2度目の音が札になって自分の山札へ跳ねていく


func _init() -> void:
	hit = .72
	total = .94
	up = 140.0


func forms() -> Array:
	return [
		SandForms.part(card, "knob", func(at: Vector2) -> bool: return at.y < -0.3),
		SandForms.part(card, "dome", func(at: Vector2) -> bool: return at.y >= -0.3),
		SandForms.slip()
	]


func open() -> void:
	var hang := near(0, 84)
	var dome := actor(96.0, hang, {"shape": forms()[1], "source": from})
	var knob := actor(96.0, hang, {"shape": forms()[0], "source": from})
	for each: SandActor in [dome, knob]:
		each.form(0.18).at(0.54).crumble(0.30, Vector2.ZERO, 70.0)
	for i in 2:
		var beat := 0.20 + 0.16 * i
		knob.at(beat).by(Vector2(0, 9), 0.04, SandActor.IN).by(Vector2(0, -9), 0.08, SandActor.OUT)
		dome.at(beat + 0.04).shake(Vector2(4, 0), 4.0, 0.12)
		ring(hang, (70.0 + 36.0 * i) * zoom, beat + 0.04)
	deal(hang + Vector2(0, -34) * zoom, 0.46, 0.26)
