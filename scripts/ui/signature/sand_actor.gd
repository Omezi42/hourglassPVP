class_name SandActor
extends RefCounted
## 砂の像(または渦)1体の振り付け(Architecture.md 10.10.4節)。`SandPlay.actor()` / `whirl()` が作る。
##
## 動きは書いた順に続けて起こる。直前の動きと一緒に始めたいときは `meanwhile()` を、時刻を決めたいときは
## `at()` を挟む。位置・向き・大きさは、それぞれ前に書いた動きの終わりの姿から次を始める。
## 時間は通常の尺の秒、`by()` と揺れの幅は駒の拡大を掛ける前の px。

## 進み方。EVEN 一定 / SOFT 両端がゆるい / OUT 出だしが速い / IN 終わりが速い / OVER 行き過ぎて戻る。
enum { EVEN, SOFT, OUT, IN, OVER }

const OUT_CURVE := 0.42
const IN_CURVE := 2.4

var node: Node2D
## 位置と大きさを持つ台。寝かせた円盤だけ、像の外側に縦を縮めた台を挟む(台の上で像が回る)。
var seat: Node2D
var lying := Vector2.ONE
var zoom := 1.0

var _now := 0.0
var _last := 0.0
var _moves: Array[Beat] = []
var _turns: Array[Beat] = []
var _sizes: Array[Beat] = []
var _fades: Array[Beat] = []
var _gathers: Array[Beat] = []
var _looses: Array[Beat] = []
var _shakes: Array[Beat] = []
var _sways: Array[Beat] = []


## 動き1つ。`arc` は山なりの高さ(位置だけ)、`cycles` は揺れの回数(揺れだけ)。
class Beat:
	extends RefCounted
	var start := 0.0
	var length := 0.0
	var from: Variant
	var to: Variant
	var curve := EVEN
	var arc := 0.0
	var cycles := 0.0


static func eased(k: float, curve: int) -> float:
	match curve:
		SOFT:
			return k * k * (3.0 - 2.0 * k)
		OUT:
			return ease(k, OUT_CURVE)
		IN:
			return pow(k, IN_CURVE)
		OVER:
			return SignatureMove.back_out(k)
	return k


func _init(p_node: Node2D, p_zoom: float, position: Vector2, rotation: float) -> void:
	node = p_node
	seat = p_node
	zoom = p_zoom
	_put(_moves, 0.0, position, position, EVEN)
	_put(_turns, 0.0, rotation, rotation, EVEN)
	_put(_sizes, 0.0, p_node.scale, p_node.scale, EVEN)
	_now = 0.0
	node.visible = false


# --- 時間 ---------------------------------------------------------------


func at(t: float) -> SandActor:
	_now = t
	return self


func wait(seconds: float) -> SandActor:
	_now += seconds
	return self


## 次の動きを、直前の動きと同じ時に始める。
func meanwhile() -> SandActor:
	_now = _last
	return self


# --- 動き ---------------------------------------------------------------


## 砂が寄って像になる。
func form(seconds: float) -> SandActor:
	return _add(_gathers, seconds, 0.0, 1.0, EVEN)


func fly(to: Vector2, seconds: float, curve := SOFT, arc := 0.0) -> SandActor:
	_add(_moves, seconds, _moves.back().to, to, curve)
	_moves.back().arc = arc * zoom
	return self


func by(offset: Vector2, seconds: float, curve := SOFT, arc := 0.0) -> SandActor:
	return fly((_moves.back().to as Vector2) + offset * zoom, seconds, curve, arc)


func turn(to: float, seconds: float, curve := SOFT) -> SandActor:
	return _add(_turns, seconds, _turns.back().to, to, curve)


func spin(more: float, seconds: float, curve := EVEN) -> SandActor:
	return turn(float(_turns.back().to) + more, seconds, curve)


func size(to: Vector2, seconds: float, curve := SOFT) -> SandActor:
	return _add(_sizes, seconds, _sizes.back().to, to, curve)


func grow(to: float, seconds: float, curve := SOFT) -> SandActor:
	return size(Vector2.ONE * to, seconds, curve)


## 羽ばたく・裏返りながら回る。横幅を `narrow` まで縮めて戻すのを `times` 回。
func flap(times: int, seconds: float, narrow := 0.5) -> SandActor:
	var start := _now
	var whole: Vector2 = _sizes.back().to
	for i in times:
		size(Vector2(whole.x * narrow, whole.y), seconds / times * 0.5, EVEN)
		size(whole, seconds / times * 0.5, EVEN)
	_last = start
	return self


func fade(to: float, seconds: float) -> SandActor:
	var before: float = 1.0 if _fades.is_empty() else _fades.back().to
	return _add(_fades, seconds, before, to, EVEN)


## だんだん収まる震え。
func shake(width: Vector2, cycles: float, seconds: float) -> SandActor:
	_add(_shakes, seconds, width * zoom, Vector2.ZERO, EVEN)
	_shakes.back().cycles = cycles
	return self


## だんだん収まる首振り。
func sway(angle: float, cycles: float, seconds: float) -> SandActor:
	_add(_sways, seconds, angle, 0.0, EVEN)
	_sways.back().cycles = cycles
	return self


## 崩れて砂に戻る。`wind` は流れる向き、`fall` は落ちる量。
func crumble(seconds: float, wind := Vector2.ZERO, fall := 60.0) -> SandActor:
	if node is SandFigure:
		(node as SandFigure).blow_toward(wind * zoom, fall * zoom)
	return _add(_looses, seconds, 0.0, 1.0, EVEN)


# --- 読み出し -------------------------------------------------------------


## いま書き終えたところの時刻。
func now() -> float:
	return _now


func where(t: float) -> Vector2:
	var beat := _current(_moves, t)
	var k := _k(beat, t)
	var spot: Vector2 = (beat.from as Vector2).lerp(beat.to, eased(k, beat.curve))
	spot.y -= beat.arc * sin(k * PI)
	for each in _shakes:
		spot += (each.from as Vector2) * _swing(each, t)
	return spot


func heading(t: float) -> float:
	var beat := _current(_turns, t)
	var angle := lerpf(beat.from, beat.to, eased(_k(beat, t), beat.curve))
	for each in _sways:
		angle += float(each.from) * _swing(each, t)
	return angle


func pose(t: float) -> void:
	node.visible = not _gathers.is_empty() and t >= _gathers[0].start
	if not node.visible:
		return
	seat.position = where(t)
	node.rotation = heading(t)
	var sizing := _current(_sizes, t)
	var sized := (sizing.from as Vector2).lerp(sizing.to, eased(_k(sizing, t), sizing.curve))
	seat.scale = sized * lying
	if not _fades.is_empty() and t >= _fades[0].start:
		var fading := _current(_fades, t)
		node.modulate.a = lerpf(fading.from, fading.to, _k(fading, t))
	var loose := 0.0 if _looses.is_empty() else _k(_looses[0], t)
	var gather := _k(_gathers[0], t)
	if node is SandWhirl:
		(node as SandWhirl).turn(t, SandActor.eased(gather, OUT), 1.0 - loose)
		return
	var figure := node as SandFigure
	figure.gather = gather
	figure.loose = loose


# --- 中身 ---------------------------------------------------------------


func _add(list: Array[Beat], seconds: float, from: Variant, to: Variant, curve: int) -> SandActor:
	_last = _now
	_put(list, seconds, from, to, curve)
	_now += seconds
	return self


func _put(list: Array[Beat], seconds: float, from: Variant, to: Variant, curve: int) -> void:
	var beat := Beat.new()
	beat.start = _now
	beat.length = seconds
	beat.from = from
	beat.to = to
	beat.curve = curve
	list.append(beat)


## 時刻 `t` に効いている動き(始まっているもののうち最後)。
func _current(list: Array[Beat], t: float) -> Beat:
	var found := list[0]
	for beat in list:
		if beat.start <= t:
			found = beat
	return found


func _k(beat: Beat, t: float) -> float:
	if beat.length <= 0.0:
		return 1.0 if t >= beat.start else 0.0
	return SignatureMove.phase(t, beat.start, beat.length)


func _swing(beat: Beat, t: float) -> float:
	var k := _k(beat, t)
	return sin(k * TAU * beat.cycles) * (1.0 - k)
