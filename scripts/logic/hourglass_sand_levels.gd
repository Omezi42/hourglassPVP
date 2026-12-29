class_name HourglassSandLevels
extends RefCounted
## 砂の量と傾きから、ガラスのシェーダーへ渡す砂の面を出す(Architecture.md 10.19節)。
##
## 面の高さは `tools/forms/build.py` が先に求めた表(`HourglassFormData.levels`)を引くだけにする。
## 部屋の中の点を並べ替えて求めると1回1msかかり、砂が一斉に落ちるコマに集中するため。
## **下の定数と式は build.py と対になっている。**片方だけ変えない。

const RATES := 17
const TURNS: Array[float] = [
	0.0,
	6.5,
	13.0,
	19.5,
	32.0,
	46.0,
	60.0,
	75.0,
	90.0,
	105.0,
	120.0,
	134.0,
	148.0,
	160.5,
	167.0,
	173.5,
	180.0,
]
const LEVEL_SCALE := 64.0
const BYTES := 2
## 満杯のとき部屋のどこまで砂が入るか。
const FULL := 0.90
## 下の部屋の砂の山の高さ(少ない → 多い)と、流れているあいだの上の部屋のくぼみ。
const HEAP_LOW := 0.52
const HEAP_HIGH := 0.16
const HEAP_FADE := 1.6
const HEAP_TURN_FADE := 3.0
const FUNNEL := -0.10
## 砂が無い部屋の面の位置(どこにも届かない深さ)。
const NO_SAND := 1e5
const EMPTY_RATE := 0.001


## 上の部屋の砂(xy=重力の向き z=面の位置 w=山の傾き)。`turn` はガラスの傾き(ラジアン)。
static func upper(form: HourglassFormData, rate: float, turn: float, flow: float) -> Vector4:
	var gravity := _gravity(turn)
	if rate <= EMPTY_RATE:
		return Vector4(gravity.x, gravity.y, NO_SAND, 0.0)
	var level := _table_level(form, 0, rate, turn)
	if flow > 0.0:
		var flowing := _row_level(form, TURNS.size() * 2, rate)
		level += (flowing - _row_level(form, 0, rate)) * flow
	return Vector4(gravity.x, gravity.y, level, FUNNEL * flow)


## 下の部屋の砂。液は山にならない。
static func lower(form: HourglassFormData, rate: float, turn: float, liquid: bool) -> Vector4:
	var gravity := _gravity(turn)
	if rate <= EMPTY_RATE:
		return Vector4(gravity.x, gravity.y, NO_SAND, 0.0)
	var level := _table_level(form, TURNS.size(), rate, turn)
	return Vector4(gravity.x, gravity.y, level, heap_slope(rate, turn, liquid))


## ガラスが返りきる間近か。ここからは上下の部屋を読み替え、傾きを半回転戻して描く(ガラスは上下対称)。
## 山が寝ている傾きのうちに替えるので、下へ回った砂に山が立っていく途中で絵が跳ねない。
static func upended(turn: float) -> bool:
	return cos(turn) < 0.0 and absf(sin(turn)) * HEAP_TURN_FADE < 1.0


static func heap_slope(rate: float, turn: float, liquid: bool) -> float:
	if liquid:
		return 0.0
	var still := clampf(1.0 - absf(sin(turn)) * HEAP_TURN_FADE, 0.0, 1.0)
	return lerpf(HEAP_LOW, HEAP_HIGH, clampf(rate * HEAP_FADE, 0.0, 1.0)) * still


static func _gravity(turn: float) -> Vector2:
	return Vector2(sin(turn), cos(turn))


## ガラスは左右対称なので、傾きは 0〜180 度だけを持つ。
static func _table_level(
	form: HourglassFormData, first_row: int, rate: float, turn: float
) -> float:
	var degrees := absf(rad_to_deg(wrapf(turn, -PI, PI)))
	var at := 0
	while at < TURNS.size() - 2 and degrees > TURNS[at + 1]:
		at += 1
	var between := clampf(inverse_lerp(TURNS[at], TURNS[at + 1], degrees), 0.0, 1.0)
	return lerpf(
		_row_level(form, first_row + at, rate), _row_level(form, first_row + at + 1, rate), between
	)


static func _row_level(form: HourglassFormData, row: int, rate: float) -> float:
	var at := clampf(rate, 0.0, 1.0) * (RATES - 1)
	var low := mini(int(at), RATES - 2)
	var first := (row * RATES + low) * BYTES
	return (
		lerpf(form.levels.decode_s16(first), form.levels.decode_s16(first + BYTES), at - low)
		/ LEVEL_SCALE
	)
