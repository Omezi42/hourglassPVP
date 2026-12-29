class_name SealedVessel
extends Control
## 封をした砂時計(GameDesign.md 21章)。ショップに立つ弾の姿で、開封で返す器も同じもの。**原点は足元の中央。**

const SHADOW_AT := Vector2(0.04, 0.0)
const SHADOW := Vector2(0.42, 0.04)
const SHADOW_ALPHA := 0.55
## 下の部屋に入れておく砂。
const FULL := 0.86
const WAX_DROP := 0.5

var tall := 0.0
var vessel := HourglassVessel.new()
var _shade := PaintedShape.new(_paint_shade)
var _seal := PaintedShape.new(_paint_seal)
var _neck := Vector2.ZERO
## 封の解け具合(0 = 掛かっている、1 = 落ちた)。
var _slip := 0.0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	for part: CanvasItem in [_shade, vessel, _seal]:
		add_child(part)


func show_pack(pack: PackDefinition, p_tall: float) -> void:
	tall = p_tall
	vessel.show_form(pack.vessel, tall, tall * ScreenOrientation.pixel_scale())
	seal()
	var form := HourglassForms.form(pack.vessel)
	_neck = (form.neck - Vector2(0.0, HourglassForms.FOOT_Y)) * vessel.scale
	_seal.position = _neck
	_shade.repaint()
	_seal.repaint()


## 封をして、砂を下の部屋へ戻す。
func seal() -> void:
	vessel.pour(0.0, FULL)
	_seal.rotation = 0.0
	loosen(0.0)


## ガラスを傾ける(ラジアン)。封はガラスと一緒に回る。
func tilt(angle: float) -> void:
	_seal.rotation = angle
	vessel.pour(0.0, FULL, angle)


## 返りきって、砂が上の部屋にある。
func turned() -> void:
	_seal.rotation = 0.0
	vessel.pour(FULL, 0.0)


## 上の部屋から落ちた割合(0〜1)。
func fall(gone: float) -> void:
	vessel.pour(FULL * (1.0 - gone), FULL * gone, 0.0, 1.0 if gone < 1.0 else 0.0)


## 底が抜けて、下の部屋の砂が出ていく(0〜1)。
func spill(gone: float) -> void:
	vessel.pour(0.0, FULL * (1.0 - gone))


func loosen(value: float) -> void:
	_slip = value
	_seal.modulate.a = 1.0 - value * value
	_seal.repaint()


## 首の位置(原点から)。
func neck() -> Vector2:
	return _neck


func _paint_shade(shape: PaintedShape) -> void:
	var shade := Color(SandPalette.today().plate_low, SHADOW_ALPHA)
	UiKit.glow(shape.get_canvas_item(), SHADOW_AT * tall, SHADOW * tall, shade)


func _paint_seal(shape: PaintedShape) -> void:
	PackSealPaint.cords(shape, Vector2.ZERO, tall, _slip)
	PackSealPaint.wax(shape, Vector2(0.0, _slip * _slip * WAX_DROP * tall), tall)
