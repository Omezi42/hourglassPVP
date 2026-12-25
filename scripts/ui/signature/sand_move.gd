class_name SandMove
extends SignatureMove
## 砂粒と器の動きだけで組むカードの演出(GameDesign.md 9章「カードの演出」/ Architecture.md 10.10.4節)。
##
## カードごとのスクリプトは、部品(`SandFigure` 像・`SandWhirl` 柱・砂粒・跡)を `open()` で作り、
## `pose(t)` で動かすだけ。`t` は通常の尺の秒。**砂粒は出した後に自分の時計で動く**ので、速さ・寿命は
## `spray()` を通して短縮版の尺(`pace`)へ合わせる。

const HIT_GRAINS := 110
const HIT_SPREAD := Vector2(620.0, 520.0)
const HIT_RIPPLE := 124.0
const BLESS_GRAINS := 40
const BLESS_RIPPLE := 132.0
const DULL_GRAINS := 34
const DULL_RIPPLE := 116.0
const TURN_GRAINS := 46
const TURN_REACH := Vector2(64.0, 20.0)
const TURN_SPEED := Vector2(300.0, 70.0)
const TURN_RIPPLE := 120.0
const SETTLE_GRAINS := 46
const RING_STEPS := 40
const STEP_ASIDE := 66.0
const RING_FLAT := 0.34
## 奥の列の頭上に出す像の、半分の高さの目安と、相手の体力の溝とのあき。
const HALF_FIGURE := 50.0
const ROOF_GAP := 8.0

var card: CardData
var stage: SandStage
var host: Node
## 出どころの側(`MatchState.Side`)。
var owner := MatchState.Side.A
## 1通常秒が、実際の何秒か(短縮版は1未満)。
var pace := 1.0
## 対象の足元。体力の溝を狙うときは `Vector2.INF`。`targets` と同じ順。
var feet: Array[Vector2] = []
## 出どころの駒の足元(登場では `from` と同じ)と、卓の上端を避けて `from` が下へ寄せられた量。
var foot := Vector2.ZERO
var lowered := 0.0
## 型の色へ寄せた、カードの砂の色(明・中・暗)。
var colors: Array = []

var _parts: Array[Node] = []
var _struck := false


func place(origin: Vector2, origin_zoom: float, table_top: float) -> void:
	super(origin, origin_zoom, table_top)
	foot = origin + Vector2(0.0, CardView.BOARD_ART_SIDE * 0.5 * origin_zoom)
	lowered = from.y - origin.y


func begin(p_host: Node, p_stage: SandStage, p_pace: float) -> void:
	host = p_host
	stage = p_stage
	pace = p_pace
	var sand := HourglassForms.sand_color(card.art_key())
	for color: Color in [sand.lightened(0.34), sand, sand.darkened(0.26)]:
		colors.append(EmblemStrikeFx.tint(color, style))
	open()
	pose(0.0)


func advance(t: float) -> void:
	if t >= impact_at() and not _struck:
		_struck = true
		struck()
	pose(t)


func finish() -> void:
	for part in _parts:
		part.queue_free()
	_parts.clear()


## 像の粒の並びを作っておく(`HourglassPreload`)。初めて見せるコマで作ると止まるため。
func prepare() -> void:
	SandShape.of(card)


## 登場で、器が砂から立ち始める時刻。
func stand_at() -> float:
	return 0.0


## 部品を作る。
func open() -> void:
	pass


## 部品を時刻 `t` の姿にする。
func pose(_t: float) -> void:
	pass


## 届いた瞬間。
func struck() -> void:
	pass


## 駒の頭上に出す像の置き場所。`lift` は駒のまん中からの高さ。下へ寄せられたときは、器を隠さないよう右へよける。
func overhead(lift: float) -> Vector2:
	return from + Vector2(minf(lowered, STEP_ASIDE * zoom), -lift * zoom)


## 対象の駒の頭上に出す像の置き場所。奥の列では相手の体力の溝に重ならないところまで下げ、下げたぶん右へよける。
func crest(index: int, lift: float, aside := 0.0) -> Vector2:
	var room := (targets[index].y - _roof()) / zoom - HALF_FIGURE
	var cut := maxf(lift - room, 0.0)
	return targets[index] + Vector2(aside + minf(cut, STEP_ASIDE), cut - lift) * zoom


## 上の情報帯の体力の溝の下端。像はこれより上へ出さない。
func _roof() -> float:
	var lowest := INF
	for side: int in [MatchState.Side.A, MatchState.Side.B]:
		var bar: MatchInfoBand = host.get_parent().bar_for(side)
		lowest = minf(lowest, (bar.get_transform() * bar.hp_bar_rect()).end.y)
	return lowest + ROOF_GAP


# --- 部品 ---------------------------------------------------------------


func keep(part: Node) -> void:
	host.add_child(part)
	_parts.append(part)


## カードのモチーフの形の像。粒は画面の `source` から集まってくる。
func figure(
	side: float, at: Vector2, source: Vector2, pivot := Vector2.ZERO, shape := SandShape.of(card)
) -> SandFigure:
	var made := SandFigure.make(shape, side, colors, pivot, source - at, side * 0.3)
	made.position = at
	made.gather = 0.0
	keep(made)
	return made


## 山札の字の位置。指定が無ければ出どころの側。
func deck(side := owner) -> Vector2:
	var bar: MatchInfoBand = host.get_parent().bar_for(side)
	return bar.get_transform() * bar.deck_pile_rect().get_center()


## 手札の位置。指定が無ければ出どころの側。
func hand(side := owner) -> Vector2:
	return host.get_parent().effects.hand_center(side)


## 出どころから見た相手の側。
func foe() -> int:
	return MatchState.other_side(owner)


## 相手の側への縦の向き。上なら-1、下なら1。
func ahead() -> float:
	return -1.0 if owner == host.get_parent().my_side else 1.0


func spray(count: int, area: Vector2, velocity: Vector2, spread: Vector2) -> SandGrains.Spray:
	var made := SandGrains.spray(count, colors, area, velocity / pace)
	made.spread = spread / pace
	made.gravity /= pace * pace
	made.life *= pace
	return made


# --- 結果の印(型ごとに全カード共通) --------------------------------------


## 打撃: 当たった所から砂が弾け、足元に波紋が走る。
func strike(index: int, push: Vector2) -> void:
	var hit := spray(_share(HIT_GRAINS), Vector2(26, 34) * zoom, push, HIT_SPREAD)
	hit.size = 3.8
	stage.grains.burst(targets[index], hit)
	if feet[index] != Vector2.INF:
		stage.traces.ripple(stage.ground_at(feet[index].y), feet[index], HIT_RIPPLE * zoom)


## 恵与: 明るい砂が降り、足元に明るい波紋が広がる。
func bless(index: int) -> void:
	var soft := spray(
		_share(BLESS_GRAINS), Vector2(36, 40) * zoom, Vector2(0, -70), Vector2(130, 90)
	)
	soft.gravity *= 0.25
	if feet[index] != Vector2.INF:
		soft.floor_y = feet[index].y
		var dark: Color = (colors[2] as Color).darkened(SandTraces.DARK_SHADE)
		stage.traces.tinted_ripple(
			feet[index], BLESS_RIPPLE * zoom, colors[0], dark, SandTraces.RIPPLE_SECONDS, false
		)
	stage.grains.burst(targets[index], soft)


## 払拭: くすんだ波紋が足元へ縮み、くすんだ砂が抜けて昇る。
func dull(index: int) -> void:
	var lost := spray(
		_share(DULL_GRAINS), Vector2(34, 40) * zoom, Vector2(0, -90), Vector2(110, 90)
	)
	lost.gravity *= -0.12
	lost.life = 0.55 * pace
	stage.grains.burst(targets[index], lost)
	if feet[index] != Vector2.INF:
		glow(feet[index], DULL_RIPPLE, true)


## 反転: 砂が駒の左右を逆向きに回り込む。
func turn_over(index: int) -> void:
	var reach := TURN_REACH * zoom
	for way: float in [-1.0, 1.0]:
		var speed := Vector2(-way * TURN_SPEED.x, way * TURN_SPEED.y - 40.0) * zoom
		var side := spray(_share(TURN_GRAINS), Vector2(12, 34) * zoom, speed, Vector2(70, 90))
		side.gravity *= 0.1
		side.life = 0.42 * pace
		stage.grains.burst(targets[index] + Vector2(way * reach.x, way * -reach.y), side)
	if feet[index] != Vector2.INF:
		glow(feet[index], TURN_RIPPLE)


## 静止: 着いた所で砂が小さく跳ねる。
func settle(at: Vector2) -> void:
	var puff := spray(SETTLE_GRAINS, Vector2(16, 5) * zoom, Vector2(0, -60), Vector2(160, 90))
	puff.life = 0.36 * pace
	stage.grains.burst(at, puff)


## 明るい波紋(カードの砂の色)。`inward` なら縮む。
func glow(at: Vector2, radius: float, inward := false) -> void:
	var dark: Color = (colors[2] as Color).darkened(SandTraces.DARK_SHADE)
	stage.traces.tinted_ripple(
		at, radius * zoom, colors[0], dark, SandTraces.RIPPLE_SECONDS, inward
	)


## 砂の面を走る輪。`middle` から外へ、`radius` まで。
func ring(middle: Vector2, radius: float, delay: float) -> void:
	for i in RING_STEPS:
		var way := Vector2.from_angle(TAU * i / RING_STEPS)
		var speed := way * Vector2(1.0, RING_FLAT) * radius * 2.6
		var grain := spray(2, Vector2(5, 3), speed, Vector2(20, 8))
		grain.gravity = 0.0
		grain.life = 0.42 * pace
		grain.delay = delay * pace
		grain.size = 3.4
		stage.grains.burst(middle + way * Vector2(1.0, RING_FLAT) * radius * 0.2, grain)


func _share(count: int) -> int:
	return maxi(roundi(count / sqrt(float(targets.size()))), 1)
