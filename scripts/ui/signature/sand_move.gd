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
const RING_STEPS := 40
const STEP_ASIDE := 66.0
const RING_FLAT := 0.34

var card: CardData
var stage: SandStage
var host: Node
## 1通常秒が、実際の何秒か(短縮版は1未満)。
var pace := 1.0
## 対象の足元。体力の溝を狙うときは `Vector2.INF`。`targets` と同じ順。
var feet: Array[Vector2] = []
## 効果の出どころの駒の足元と、卓の上端を避けて `from` が下へ寄せられた量。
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


## 引く側の山札の字の位置。`targets[0]` がその側の体力の溝のとき(引く効果)だけ使う。
func deck() -> Vector2:
	var screen := host.get_parent()
	for side: int in [MatchState.Side.A, MatchState.Side.B]:
		var bar: MatchInfoBand = screen.bar_for(side)
		var place := bar.get_transform()
		if (place * bar.hp_bar_rect().get_center()).is_equal_approx(targets[0]):
			return place * bar.deck_pile_rect().get_center()
	return targets[0]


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
