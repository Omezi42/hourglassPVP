class_name SandBrush
extends SandMove
## カードの演出が砂粒と色を置く部品(Architecture.md 10.10.4節)。振り付けは `SandPlay` が持つ。
## 時刻は通常の尺の秒、長さは駒の拡大を掛ける前の px。

const LIGHT := 0.34
const DARK := 0.26
## 払拭の色へ寄せる割合。粒まで同じだけくすませると、暗い列の上で何の像か読めない。
const DULL_SHARE := 0.4
## これより暗い色は、暗い列の上でも見えるところまで明るくする。
const DIM := 0.28
const LIFT := 0.3
## 砂の面に寝かせた輪の、縦の縮み。
const TILT := Vector2(1.0, 0.45)

# --- 砂粒 ---------------------------------------------------------------


## `how`: area 出る広さ / wild 速さのばらつき / life 寿命 / fall 重さの割合 / size 粒 / hue 色 / floor 床の高さ
func puff(at: Vector2, start: float, count: int, push := Vector2.ZERO, how := {}) -> void:
	stage.grains.burst(at, _spray(count, start, push, how))


## `at` から `seconds` のあいだ噴き続ける。
func jet(at: Vector2, start: float, seconds: float, count: int, push: Vector2, how := {}) -> void:
	trace(func(_k: float) -> Vector2: return at, start, seconds, count, push, how)


## `path`(0〜1)の上を動きながら出す。
func trace(
	path: Callable, start: float, seconds: float, count: int, push := Vector2.ZERO, how := {}
) -> void:
	stage.grains.trail(seconds * pace, path, _spray(count, start, push, how))


## 像の通った後に尾を引く。
func tail(who: SandActor, start: float, seconds: float, count: int, how := {}) -> void:
	var soft := {"area": Vector2(12, 12), "wild": Vector2(44, 44), "life": 0.3, "fall": 0.14}
	soft.merge(how, true)
	var path := func(k: float) -> Vector2: return who.where(start + seconds * k)
	trace(path, start, seconds, count, Vector2.ZERO, soft)


## `at` から `to` へ山なりに流れ、`start + seconds` までに着ききる。
func flow(
	at: Vector2, to: Vector2, start: float, seconds: float, count: int, lift := 40.0, how := {}
) -> void:
	var stream := _spray(count, start, Vector2.ZERO, how)
	var lag: float = how.get("lag", 0.35)
	stream.life = seconds * (1.0 - lag) * pace
	var wide: Vector2 = how.get("spread", Vector2(16, 12)) * zoom
	stage.grains.stream(at, to, wide, lift * zoom, seconds * lag * pace, stream)


## `path`(0〜1)をなぞって砂の線を引き、`hold` のあいだ残す。
func line(path: Callable, start: float, seconds: float, hold: float, count: int, how := {}) -> void:
	var still := {"area": Vector2(2, 2), "wild": Vector2(6, 6), "life": hold, "fall": 0.0}
	still.merge(how, true)
	trace(path, start, seconds, count, Vector2.ZERO, still)


## まっすぐ、または垂れた(`sag` が正)線の道。
func span(a: Vector2, b: Vector2, sag := 0.0) -> Callable:
	return func(k: float) -> Vector2: return a.lerp(b, k) + Vector2(0.0, sag * zoom * sin(k * PI))


## ひび・稲妻の道。`wide` は左右へ折れる幅、`bends` は折れる数。
func jagged(a: Vector2, b: Vector2, wide: float, bends: int) -> Callable:
	var random := RandomNumberGenerator.new()
	random.seed = roundi(a.x + b.x * 3.0 + b.y)
	var points := PackedVector2Array([a])
	var across := (b - a).normalized().orthogonal() * wide * zoom
	for i in range(1, bends + 1):
		var side := 1.0 if i % 2 == 0 else -1.0
		points.append(a.lerp(b, i / (bends + 1.0)) + across * side * random.randf_range(0.4, 1.0))
	points.append(b)
	return func(k: float) -> Vector2:
		var place := clampf(k, 0.0, 1.0) * (points.size() - 1)
		var index := mini(int(place), points.size() - 2)
		return points[index].lerp(points[index + 1], place - index)


## 平たい輪の道。
func round_path(middle: Vector2, radius: Vector2, begin_at := 0.0, turns := 1.0) -> Callable:
	return func(k: float) -> Vector2:
		return middle + Vector2.from_angle(begin_at + TAU * turns * k) * radius * zoom


## `middle` から回りながら砂の面を外へ広がる道。`reach` は横の半径(画面px)。
func spiral(middle: Vector2, begin_at: float, turns: float, reach: float) -> Callable:
	return func(k: float) -> Vector2:
		var out := Vector2.from_angle(begin_at + TAU * turns * k) * TILT
		return middle + out * lerpf(40.0 * zoom, reach, k)


func _spray(count: int, start: float, push: Vector2, how: Dictionary) -> SandGrains.Spray:
	var made := spray(
		count, how.get("area", Vector2(8, 8)) * zoom, push, how.get("wild", Vector2(90, 90))
	)
	made.colors = how.get("hue", colors)
	made.life = how.get("life", 0.42) * pace
	made.gravity *= how.get("fall", 1.0)
	made.size = how.get("size", 3.0)
	made.floor_y = how.get("floor", SandGrains.NO_FLOOR)
	made.delay = start * pace
	return made


# --- 色と形 ---------------------------------------------------------------


## 素材の色から作る3色(明・中・暗)。型の色へは寄せる。
func hues(color: Color) -> Array:
	var made := []
	for each: Color in [color.lightened(LIGHT), color, color.darkened(DARK)]:
		made.append(_toned(each))
	return made


## 像の色の、カードの砂の3色。
func body() -> Array:
	return hues(HourglassForms.sand_color(card.art_key()))


func _toned(color: Color) -> Color:
	var made := EmblemStrikeFx.tint(color, style)
	if style != CardEnums.EffectVisualStyle.DRAIN:
		return made
	made = color.lerp(made, DULL_SHARE)
	return made.lightened(LIFT) if made.get_luminance() < DIM else made


func fire() -> Array:
	return [UiPalette.FUSE_SPARK, UiPalette.EMBER, UiPalette.EMBER_DEEP]


func water() -> Array:
	return hues(UiPalette.POUR_WATER)


## 下の砂の面の色とカードの色を混ぜた、足元の砂ぼこり。
func dust(at: Vector2) -> Array:
	return stage.ground_at(at.y).dust + colors


## ほかのカードのモチーフ(雫・炎・葉などの小道具)。
func motif(id: String, fineness := SandShape.FINE) -> SandShape:
	return SandShape.of(CardLibrary.find_by_id(id), fineness)
