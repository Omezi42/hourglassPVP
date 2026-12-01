extends SignatureMove
## アンバーの設置(GameDesign.md 9章):駒から琥珀色の樹脂が波紋のように盤へ広がり、届いた駒から順に、とろりとした
## 琥珀の玉が足元から膨らんで駒を包み、白い照りが光って固まる(恵与。千年後に見つかるのはこの盤面だ)。

const SPREAD := 0.42
const SWELL := 0.2
## 波紋の届く遠さ(画面px)、琥珀の玉の半分の大きさ、照りの位置。
const REACH := 420.0
const GLOB := Vector2(32.0, 40.0)
const GLINT := Vector2(-12.0, -18.0)
## 琥珀の玉の透け具合(駒が透けて見える)。
const RESIN_ALPHA := 0.42


func impact_at() -> float:
	return SPREAD + SWELL


func reaches(index: int, t: float) -> bool:
	return t >= _arrive(index) + SWELL


func duration() -> float:
	var last := SPREAD
	for i in range(targets.size()):
		last = maxf(last, _arrive(i))
	return last + SWELL + FADE


func draw(item: CanvasItem, t: float) -> void:
	if targets.is_empty():
		return
	var ci := item.get_canvas_item()
	var alpha := fade_alpha(t)
	var wave := phase(t, 0.0, SPREAD)
	if wave > 0.0 and wave < 1.0:
		var r := REACH * ease(wave, 0.6)
		ShapePaint.arc(
			ci,
			from,
			r,
			0.0,
			TAU,
			48,
			Color(UiPalette.AMBER_RESIN, alpha * 0.5 * (1.0 - wave)),
			5.0,
			true
		)
	for i in range(targets.size()):
		var swell := ease(phase(t, _arrive(i), SWELL), 0.5)
		if swell <= 0.0:
			continue
		var at := targets[i]
		var half := GLOB * swell
		var center := at + Vector2(0.0, GLOB.y * (1.0 - swell))
		ShapePaint.convex_polygon(
			ci, MirrorPaint.ellipse(center, half), Color(UiPalette.AMBER_RESIN, alpha * RESIN_ALPHA)
		)
		var rim := MirrorPaint.ellipse(center, half)
		rim.append(rim[0])
		ShapePaint.polyline(ci, rim, Color(UiPalette.AMBER_RESIN, alpha), 2.4, true)
		ShapePaint.circle(
			ci, center + GLINT * swell, 4.0 * swell, Color(UiPalette.IVORY, alpha * 0.85)
		)
		SignaturePaint.boon_ring(item, at, phase(t, _arrive(i) + SWELL, FADE), alpha)


## 波紋が対象 `index` へ届く時刻。遠い駒ほど遅い。
func _arrive(index: int) -> float:
	var far := clampf(from.distance_to(targets[index]) / REACH, 0.0, 1.0)
	return SPREAD * ease(far, 1.6)
