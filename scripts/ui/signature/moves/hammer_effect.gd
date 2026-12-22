extends SandMove
## ハンマーの設置(GameDesign.md 9章): 砂が対象の上へ集まって大きな戦鎚になり、振りかぶって打ち下ろす。
## 当たった所で砕けて元の砂に戻る。

const FORM := 0.26
const RAISE := 0.18
const STRIKE := 0.12
const SIDE := 126.0
## 像の中の握りの位置(紋章は頭が左上・柄の端が右下)と、頭のまん中までの長さ。
const GRIP := Vector2(0.44, 0.46)
const REACH := 0.80
## 握りの高さ(対象のまん中から上へ)。
const GRIP_LIFT := 44.0
## 構え・振りかぶり・打ち下ろしの向き(像の傾き)。
const READY := 0.95
const RAISED := 1.92
const DOWN := -0.56
## 画面の右寄りの対象には、左から打つ。
const MIRROR_AT := 0.62
const RECOIL := 0.10

var _hammer: SandFigure
## 右から打つなら1、左からなら-1。
var _way := 1.0


func impact_at() -> float:
	return FORM + RAISE + STRIKE


func duration() -> float:
	return impact_at() + 0.34


func open() -> void:
	var side := SIDE * zoom
	var wide := stage.grains.get_viewport_rect().size.x
	_way = -1.0 if targets[0].x > wide * MIRROR_AT else 1.0
	var grip := targets[0] + Vector2(REACH * side * _way, -GRIP_LIFT * zoom)
	_hammer = figure(side, grip, from, GRIP)
	_hammer.scale.x = _way


func pose(t: float) -> void:
	_hammer.gather = phase(t, 0.0, FORM * 1.25)
	var angle := lerpf(READY, RAISED, ease(phase(t, FORM * 0.8, RAISE + FORM * 0.2), 0.45))
	angle = lerpf(angle, DOWN, pow(phase(t, FORM + RAISE, STRIKE), 2.4))
	var after := phase(t, impact_at(), 0.34)
	angle += RECOIL * sin(minf(after * 2.0, 1.0) * PI)
	_hammer.rotation = angle * _way
	if after > 0.0:
		_hammer.blow_toward(Vector2(30.0, -10.0), 90.0)
		_hammer.loose = ease(after, 0.7)


func struck() -> void:
	strike(0, Vector2(-120.0 * _way, 200.0))
	var splash := spray(70, Vector2(60, 6) * zoom, Vector2(0, -260), Vector2(760, 200))
	splash.floor_y = feet[0].y
	stage.grains.burst(feet[0], splash)
