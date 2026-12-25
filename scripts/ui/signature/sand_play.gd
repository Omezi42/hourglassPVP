class_name SandPlay
extends SandBrush
## 振り付けで組むカードの演出(GameDesign.md 9章「カードの演出」/ Architecture.md 10.10.4節)。
##
## カードごとのスクリプトは `_init()` で届く時刻と尺を決め、`open()` で像(`SandActor`)・砂粒・跡を
## 時刻つきで並べるだけ。動かすのも、届いたときに型ごとの結果の印を出すのも、ここがする。
## 時刻はすべて通常の尺の秒、長さは駒の拡大を掛ける前の px で書く。

const SLIP_SIDE := 62.0
const SLIP_SMALL := 0.55
const SLIP_ARC := 54.0
const SLIP_TURN := 0.5
const SLIP_GONE := 0.1
## 登場で、器の頭の高さ(足元から)。
const HEAD := 140.0

## 届く時刻・全体の尺・`from` から上へ出る高さ(登場では、いちばん高い像のまん中の高さ)。
var hit := 0.5
var total := 0.8
var up := 0.0
## 対象ごとの届く時刻。空なら全部 `hit`。
var arrivals: Array[float] = []

var _actors: Array[SandActor] = []
var _cues: Array[Dictionary] = []
var _landed: Array[bool] = []
## 登場で、像のまん中を置いてよいいちばん上の高さ。
var _ceiling := INF


func impact_at() -> float:
	return hit


func duration() -> float:
	return total


func top_extent() -> float:
	return up * zoom


func reaches(index: int, t: float) -> bool:
	return t >= (arrivals[index] if index < arrivals.size() else hit)


func prepare() -> void:
	forms()


## 使う像の形。`prepare()` が対局の始めに作って控える。
func forms() -> Array:
	return [SandShape.of(card)]


func begin(p_host: Node, p_stage: SandStage, p_pace: float) -> void:
	_landed.resize(targets.size())
	_landed.fill(false)
	host = p_host
	if _is_entrance():
		_ceiling = maxf((from.y - _roof()) / zoom - HALF_FIGURE, HEAD)
	super(p_host, p_stage, p_pace)


func finish() -> void:
	super()
	_actors.clear()
	_cues.clear()


func advance(t: float) -> void:
	for cue in _cues:
		if not cue["done"] and t >= cue["at"]:
			cue["done"] = true
			(cue["what"] as Callable).call()
	for i in targets.size():
		if not _landed[i] and reaches(i, t):
			_landed[i] = true
			land(i)
	super(t)


func pose(t: float) -> void:
	for each in _actors:
		each.pose(t)


## 対象 `index` へ届いた瞬間。型ごとの結果の印を出す。
func land(index: int) -> void:
	match style:
		CardEnums.EffectVisualStyle.STRIKE:
			strike(index, (targets[index] - from).normalized() * 160.0)
		CardEnums.EffectVisualStyle.DESCEND:
			bless(index)
		CardEnums.EffectVisualStyle.DRAIN:
			dull(index)
		CardEnums.EffectVisualStyle.SPIN:
			turn_over(index)
		CardEnums.EffectVisualStyle.PULSE:
			settle(targets[index])


# --- 置き場所 -------------------------------------------------------------


## 出どころの駒(登場では足元)から。`high` は上へ。頭上の像は `overhead()` と同じだけ脇へよける。
## 登場では、頭より上の像を奥の列で相手の体力の溝に重ならない高さまで詰める。
func near(aside: float, high: float) -> Vector2:
	var step := minf(lowered / zoom, STEP_ASIDE) if high > 0.0 else 0.0
	if _is_entrance() and high > HEAD and up > _ceiling:
		step = minf(up - _ceiling, STEP_ASIDE)
		high = remap(high, HEAD, up, HEAD, _ceiling)
	return from + Vector2(aside + step, -high) * zoom


func _is_entrance() -> bool:
	return from == foot


## 対象の駒のまん中から。
func over(index: int, high: float, aside := 0.0) -> Vector2:
	return targets[index] + Vector2(aside, -high) * zoom


## 対象の足元。体力の溝なら、その溝。
func base(index: int, aside := 0.0) -> Vector2:
	var spot := targets[index] if feet[index] == Vector2.INF else feet[index]
	return spot + Vector2(aside * zoom, 0.0)


## 対象が右にあれば1、左なら-1。
func side_of(index: int) -> float:
	return 1.0 if targets[index].x >= from.x else -1.0


## 対象を左から並べた番号。
func in_order() -> Array[int]:
	var order: Array[int] = []
	order.assign(range(targets.size()))
	order.sort_custom(func(a: int, b: int) -> bool: return targets[a].x < targets[b].x)
	return order


## 対象へ順に、`first` から `hit` までのあいだに届かせる。`outward` なら左からではなく、出どころに近い駒から
## (`SandBrush.spiral()` で広がる輪に合わせる)。
func arrive_in_turn(first: float, outward := false) -> void:
	if outward:
		var farthest := reach()
		arrivals.clear()
		for i in targets.size():
			arrivals.append(lerpf(first, hit, _distance(i) / farthest))
		return
	var order := in_order()
	arrivals.resize(order.size())
	for i in order.size():
		var share := 1.0 if order.size() == 1 else i / float(order.size() - 1)
		arrivals[order[i]] = lerpf(first, hit, share)


## いちばん遠い対象までの、寝かせた輪の半径。
func reach() -> float:
	var farthest := 1.0
	for i in targets.size():
		farthest = maxf(farthest, _distance(i))
	return farthest


func _distance(index: int) -> float:
	return ((base(index) - foot) / TILT).length()


## `path` を `start` から `seconds` で進む物が、横に並んだ所で届かせる。
func arrive_as(path: Callable, start: float, seconds: float) -> void:
	arrivals.resize(targets.size())
	for i in targets.size():
		arrivals[i] = hit
		for step in 40:
			if (path.call(step / 40.0) as Vector2).x >= targets[i].x:
				arrivals[i] = minf(start + seconds * step / 40.0, hit)
				break


func arrival(index: int) -> float:
	return arrivals[index] if index < arrivals.size() else hit


# --- 像 -----------------------------------------------------------------


## 像を1体置く。まだ見えず、`form()` で砂が寄って現れる。
## `how`: shape 形 / pivot 原点 / hue 色 / source 砂の来る所 / on 乗せる像 / turn 傾き / flip 左右を返す / alpha 濃さ
## / flat 寝かせる(縦の縮み。砂の面に置く円盤)
func actor(side: float, at: Vector2, how := {}) -> SandActor:
	var shape: SandShape = how.get("shape", null)
	if shape == null:
		shape = SandShape.of(card)
	var px := side * zoom
	var source: Vector2 = how.get("source", at)
	var hue: Array = (how.get("hue", body()) as Array).duplicate()
	while hue.size() < colors.size():
		hue.append(hue.back())
	var made := SandFigure.make(
		shape, px, hue, how.get("pivot", Vector2.ZERO), source - at, px * 0.3
	)
	made.gather = 0.0
	made.modulate.a = how.get("alpha", 1.0)
	if how.get("flip", false):
		made.scale.x = -1.0
	var parent: SandActor = how.get("on", null)
	if how.has("flat"):
		var seat := Node2D.new()
		seat.add_child(made)
		keep(seat)
		var lain := _direct(made, at, how.get("turn", 0.0))
		lain.seat = seat
		lain.lying = Vector2(1.0, how["flat"])
		return lain
	if parent == null:
		keep(made)
	else:
		parent.node.add_child(made)
	return _direct(made, at, how.get("turn", 0.0))


## 渦を巻く砂の柱。高さを小さくすると回る輪になる。
func whirl(
	count: int, at: Vector2, height: float, waist: Vector2, grain := 2.8, hue := colors
) -> SandActor:
	var made := SandWhirl.make(count, hue, height * zoom, waist * zoom, grain)
	keep(made)
	return _direct(made, at, 0.0)


func _direct(node: Node2D, at: Vector2, turn: float) -> SandActor:
	var made := SandActor.new(node, zoom, at, turn)
	_actors.append(made)
	return made


## 引いた札が `at` に寄り、山札へ飛んで `start + seconds` に着く。
func deal(at: Vector2, start: float, seconds: float, goal := deck()) -> SandActor:
	var way := signf(goal.x - at.x) * SLIP_TURN
	var slip := actor(SLIP_SIDE, at, {"shape": SandForms.slip()})
	slip.at(start - 0.08).form(0.14)
	slip.at(start).fly(goal, seconds, SandActor.SOFT, SLIP_ARC)
	slip.meanwhile().turn(way, seconds * 0.5).turn(0.0, seconds * 0.5)
	slip.at(start).grow(SLIP_SMALL, seconds, SandActor.EVEN).crumble(SLIP_GONE)
	tail(slip, start, seconds, 50)
	return slip


# --- 跡と合図 -------------------------------------------------------------


## 時刻 `t` に1度だけ呼ぶ。
func cue(t: float, what: Callable) -> void:
	_cues.append({"at": t, "what": what, "done": false})


## 砂の面の波紋(地面の色)。
func ripple(at: Vector2, radius: float, start: float) -> void:
	cue(start, _ripple.bind(at, radius))


func _ripple(at: Vector2, radius: float) -> void:
	stage.traces.ripple(stage.ground_at(at.y), at, radius * zoom)


func glow_at(t: float, at: Vector2, radius: float, inward := false) -> void:
	cue(t, glow.bind(at, radius, inward))
