class_name CardViewFeet
extends RefCounted
## 場の駒の足元。くぼみと輪の層・器の奥の影・器の手前へ吹き寄せた砂を持つ。

## くぼみと輪を描く層。
var layer: CardArtLayer

var _view: CardView
var _shadow: SandFoot
var _drift: SandFoot


func _init(view: CardView) -> void:
	_view = view
	layer = CardArtLayer.new(view, CardArtLayer.Part.GROUND)


func build() -> void:
	_shadow = SandFoot.new(SandFoot.Part.SHADOW)
	_shadow.visible = false
	layer.add_child(_shadow)
	_drift = SandFoot.new(SandFoot.Part.DRIFT)
	_drift.show_behind_parent = true
	_drift.visible = false
	_view.add_child(_drift)
	settle.call_deferred()


## 足元の砂の寄り具合(0 = 平ら)。
func grow(amount: float) -> void:
	if _shadow == null:
		return
	for foot: SandFoot in [_shadow, _drift]:
		foot.visible = amount > 0.0
		foot.grow = amount


## くぼみ・輪・影を、駒より下の共通の層へ移す(`CardMatchArrange`)。
## 隣の駒の数字に輪が重ならず、駒を持ち上げても砂に描いた輪は動かない。
func lay_floor(host: Control) -> void:
	if layer.get_parent() != host:
		layer.reparent(host, false)
	layer.position = _view.position
	layer.pivot_offset = _view.size * 0.5
	layer.scale = Vector2.ONE * _view.base_scale


## 足元の砂を、下の地形と同じ模様で描けるよう置き直す。枠を動かしたときに呼ぶ。
func settle() -> void:
	if _shadow == null or not _view.is_inside_tree():
		return
	var foot := Vector2(_view.size.x * 0.5, CardView.FOOT_Y)
	var under := _view.ground if _view.ground != null else SandGround.loose()
	var at := _view.on_screen(foot)
	var zoom := _view.host_scale() * _view.base_scale
	for part: SandFoot in [_shadow, _drift]:
		part.settle(under, at, foot, CardView.BOARD_ART_SIDE * zoom, zoom)
		part.self_modulate = under.tint


## 地形の明るさに合わせて、足元の砂の明るさを替える(手番の切り替わり)。
func tone(color: Color) -> void:
	if _shadow == null:
		return
	_shadow.self_modulate = color
	_drift.self_modulate = color
