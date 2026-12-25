class_name PlankSand
extends SandGrains
## 板に押された砂(Architecture.md 4.0.7節)。押した所の両脇の盛り上がりと、板の縁から出る粒。
## 画面に1つ、手前の砂より前の層へ、画面の左上を原点にして置く。

## 押した所からの横のずれ・高さ・幅。
const HEAPS: Array[Vector3] = [Vector3(-105.0, 11.0, 150.0), Vector3(118.0, 9.0, 135.0)]
const SIZE := 3.2
const SPREAD := Vector2(85.0, 80.0)
## 粒が出る高さと、落ちて止まる高さ(砂の上端から)。
const RISE := 3.0
const SETTLE := 4.0
## 沈むときに両脇へ押し出される粒。
const PUSH_GRAINS := 9
const PUSH := Vector2(105.0, -85.0)
const PUSH_AREA := Vector2(24.0, 2.0)
const PUSH_SIDE := 40.0
const PUSH_LIFE := 0.5
## 跳ね返るときに払われる粒。板の幅をこの数に分け、押した所に近いほど多く高く飛ぶ(遠い所 → 近い所)。
const SHAKE_PARTS := 12
const SHAKE_GRAINS := Vector2(4.0, 13.0)
const SHAKE_LIFT := Vector2(-120.0, -290.0)
const SHAKE_SIDE := 45.0
const SHAKE_REACH := 0.45
const SHAKE_LIFE := 0.6
const WARM_KEY := "plank_sand_warm"
const WARM_SIDE := 8

## 砂の量と勢いの倍率(板の大きさに合わせる)。
var zoom := 1.0
## 地形の姿の名前。
var _pose_name := ""
## 沈んでいる板ごとの、押された所と割合。
var _heaps: Dictionary[SinkSlab, Vector2] = {}
## いま地形へ足してある盛り上がり。
var _shown: Array[Vector3] = []


func _init(pose_name: String) -> void:
	super()
	_pose_name = pose_name


## 砂粒を初めて描くコマは、シェーダーの準備で長く止まる(Web版で90ms近く)。押した瞬間に当たらないよう、
## 置いたとき(ホームはタイトルの裏)に1度描いておく。
func _ready() -> void:
	StillBaker.render(WARM_KEY, Vector2i.ONE * WARM_SIDE, _one_grain)


static func _one_grain() -> Control:
	var held := Control.new()
	var grains := SandGrains.new()
	grains.burst(Vector2.ZERO, SandGrains.spray(1, [Color.WHITE], Vector2.ZERO, Vector2.ZERO))
	held.add_child(grains)
	return held


## `x` の所で、手前の砂が `y` より上まで来ているか。
func reaches(x: float, y: float) -> bool:
	return y > SandLand.front_of(_pose_name, -1).top_at(x)


## `slab` に押された `x` の両脇を、`share` の割合だけ盛り上げる。0で平らに戻す。
func heap(slab: SinkSlab, x: float, share: float) -> void:
	if share > 0.0:
		_heaps[slab] = Vector2(x, share)
	else:
		_heaps.erase(slab)
	var extra: Array[Vector3] = []
	for pushed: Vector2 in _heaps.values():
		for one in HEAPS:
			extra.append(Vector3(pushed.x + one.x * zoom, one.y * zoom * pushed.y, one.z * zoom))
	if not _is_shown(extra) and SandLand.heap(_pose_name, extra):
		_shown = extra


func _is_shown(extra: Array[Vector3]) -> bool:
	if extra.size() != _shown.size():
		return false
	for i in extra.size():
		if not extra[i].is_equal_approx(_shown[i]):
			return false
	return true


func push_out(x: float) -> void:
	for way: float in [-1.0, 1.0]:
		var push := PUSH * Vector2(way, 1.0)
		_fling(x + way * PUSH_SIDE * zoom, PUSH_GRAINS, PUSH_AREA * zoom, push, PUSH_LIFE)


## 板の左端 `from` から幅 `wide` の縁の砂を払う。`x` は押していた所。
func shake_off(x: float, from: float, wide: float) -> void:
	var part := wide / SHAKE_PARTS
	for i in SHAKE_PARTS:
		var at := from + part * (i + 0.5)
		var near := maxf(1.0 - absf(at - x) / (wide * SHAKE_REACH), 0.0)
		var push := Vector2(signf(at - x) * SHAKE_SIDE, lerpf(SHAKE_LIFT.x, SHAKE_LIFT.y, near))
		var count := roundi(lerpf(SHAKE_GRAINS.x, SHAKE_GRAINS.y, near))
		_fling(at, count, Vector2(part * 0.5, PUSH_AREA.y * zoom), push, SHAKE_LIFE)


func _fling(x: float, count: int, area: Vector2, push: Vector2, seconds: float) -> void:
	var palette := SandPalette.today()
	var colors := [palette.sand_hi, palette.sand_mid, palette.accent]
	var how := SandGrains.spray(count, colors, area, push * zoom)
	how.spread = SPREAD * zoom
	how.life = seconds
	how.size = SIZE * zoom
	var top := SandLand.front_of(_pose_name, -1).top_at(x)
	how.floor_y = top + SETTLE
	burst(Vector2(x, top - RISE), how)
