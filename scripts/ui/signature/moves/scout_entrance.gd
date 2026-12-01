extends SignatureMove
## スカウトの登場(GameDesign.md 9章):着地すると台座の脇に木の三脚の真鍮の望遠鏡が立ち上がり、筒が伸びて遠くを向くと、
## レンズがきらりと光って先へ細い光の筋が伸びる(丘の上からは次の一歩が見える)。

const RAISE := 0.14
const EXTEND := 0.14
const LOOK := 0.16
## 三脚の頭の位置(台座の上面の中心から)と脚の長さ、筒の向き(ラジアン)と縮めた長さ・伸ばした長さ・太さ、光の筋の長さ。
const MOUNT := Vector2(36.0, -14.0)
const LEG := 16.0
const AIM := -0.85
const SHORT := 16.0
const LONG := 34.0
const TUBE := 4.5
const BEAM := 60.0
const TOP := 100.0


func top_extent() -> float:
	return TOP * zoom


func impact_at() -> float:
	return CardUnitFx.LAND_DURATION


func duration() -> float:
	return impact_at() + RAISE + EXTEND + LOOK + FADE


func sound() -> int:
	return SoundBank.Sfx.SIG_SCOUT


func draw(item: CanvasItem, t: float) -> void:
	if t < impact_at():
		return
	var ci := item.get_canvas_item()
	var alpha := fade_alpha(t) * minf(phase(t, impact_at(), 0.05) * 2.0, 1.0)
	var raise := back_out(phase(t, impact_at(), RAISE))
	var mount := from + Vector2(MOUNT.x, MOUNT.y * raise) * zoom
	for a: float in [PI * 0.5 - 0.5, PI * 0.5, PI * 0.5 + 0.5]:
		var leg := PackedVector2Array([mount, mount + Vector2.from_angle(a) * LEG * zoom * raise])
		ShapePaint.polyline(ci, leg, Color(UiPalette.INK_950, alpha), 4.4, true)
		ShapePaint.polyline(ci, leg, Color(UiPalette.DUEL_GRIP, alpha), 2.6, true)
	var extend := ease(phase(t, impact_at() + RAISE, EXTEND), 0.5)
	var dir := Vector2.from_angle(lerpf(-0.2, AIM, raise))
	var length := lerpf(SHORT, LONG, extend) * zoom
	var back := mount - dir * length * 0.35
	var tip := mount + dir * length * 0.65
	var mid := back.lerp(tip, 0.5)
	_tube(ci, back, tip, TUBE * 2.0 * zoom, alpha)
	_tube(ci, back, mid, TUBE * 2.6 * zoom, alpha)
	ShapePaint.circle(ci, tip, TUBE * zoom, Color(UiPalette.PEEK_LIGHT, alpha))
	ShapePaint.circle(ci, mount, 2.6 * zoom, Color(UiPalette.SEAL_BRASS, alpha))
	var look := phase(t, impact_at() + RAISE + EXTEND, LOOK)
	if look > 0.0:
		PeekPaint.beam(
			item, tip, tip + dir * BEAM * zoom, ease(look, 0.5), alpha * (1.0 - look * 0.4)
		)
		SignaturePaint.card_glint(item, tip, 14.0 * zoom, look, alpha)


func _tube(ci: RID, a: Vector2, b: Vector2, width: float, alpha: float) -> void:
	var tube := PackedVector2Array([a, b])
	ShapePaint.polyline(ci, tube, Color(UiPalette.INK_950, alpha), width + 2.6, true)
	ShapePaint.polyline(ci, tube, Color(UiPalette.TOLL_BRASS, alpha), width, true)
