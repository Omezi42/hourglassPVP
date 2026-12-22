class_name SealMarkPaint
extends RefCounted
## 駒の足元に出す封じの小さな印(GameDesign.md 9章。封じの刻)。鎖は「次の手番は攻撃できない」、
## 檻はケージの封じ。足元の手前左、攻撃力の数字と器の足のあいだに置く小さな札(丸い地に鎖か檻)。
## 描画だけを持つ(状態は `CardView.lock_mark`)。多角形は `UiKit` / `ShapePaint` を通す(Pitfalls.md)。

## 足元の中央から見た、札の中心の位置。
const CENTER := Vector2(-23.0, 2.0)
## 札の半径と、縁・記号の線の太さ。
const TOKEN_RADIUS := 10.5
const RIM_WIDTH := 1.4
const SYMBOL_WIDTH := 1.6
## 鎖: 斜めに噛み合う2つの環。環の半径(長い辺・短い辺)・傾き・中心のずれ。
const LINK_RADII := Vector2(5.2, 3.0)
const LINK_ANGLE := 0.6
const LINK_OFFSET := 2.9
const LINK_SEGMENTS := 14
## 檻: 枠の大きさ・角の丸み・縦の棒の数。
const CAGE_HALF := Vector2(5.4, 5.0)
const CAGE_CORNER := 2.2
const CAGE_BARS := 2


## `caged` が真なら檻、偽なら鎖。`CardSealEffects` を型で持たない(読み込みが輪になるため。Pitfalls.md)。
static func draw(ci: RID, caged: bool, foot: Vector2) -> void:
	var center := foot + CENTER
	var palette := SandPalette.today()
	ShapePaint.circle(ci, center, TOKEN_RADIUS + RIM_WIDTH, palette.accent)
	ShapePaint.circle(ci, center, TOKEN_RADIUS, palette.plate_low)
	if caged:
		_cage(ci, center, palette.text)
	else:
		_chain(ci, center, palette.text)


## 斜めに噛み合う2つの環。
static func _chain(ci: RID, center: Vector2, color: Color) -> void:
	for side in [-1.0, 1.0]:
		var at := center + Vector2(LINK_OFFSET * side, -LINK_OFFSET * side * 0.5)
		var points := UiKit.ellipse(Vector2.ZERO, LINK_RADII, LINK_SEGMENTS)
		var turn := Transform2D(-LINK_ANGLE * side, at)
		UiKit.stroke(ci, turn * points, color, SYMBOL_WIDTH)


## 小さな檻。枠と縦の棒。
static func _cage(ci: RID, center: Vector2, color: Color) -> void:
	var rect := Rect2(center - CAGE_HALF, CAGE_HALF * 2.0)
	UiKit.stroke(ci, UiKit.rr(rect, CAGE_CORNER), color, SYMBOL_WIDTH)
	for i in CAGE_BARS:
		var t := float(i + 1) / float(CAGE_BARS + 1)
		var x := rect.position.x + rect.size.x * t
		var bar := Rect2(x - SYMBOL_WIDTH * 0.5, rect.position.y, SYMBOL_WIDTH, rect.size.y)
		UiKit.fill(ci, UiKit.rr(bar, 0.0), color)
