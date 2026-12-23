class_name ShopPackStage
extends Control
## 空に立つ弾の器(GameDesign.md 21章「パック」)。選んだ弾が日の前に大きく立ち、ほかの弾は右の板の上に小さく立つ。
## 押すと2つの器が弧を描いて入れ替わる。縦では選んだ弾だけを出し、横へ滑って替わる。

signal picked(index: int)

const FOOT := Vector2(218.0, 453.0)
const TALL := 316.0
const PORTRAIT_FOOT := Vector2(196.0, 687.0)
const PORTRAIT_TALL := 410.0
## ほかの弾の並び(いちばん左の足元・1つの幅の上限・並びに使える幅)。
const OTHER_FOOT := Vector2(1010.0, 451.0)
const OTHER_PITCH := 150.0
const OTHER_ROOM := 300.0
const NAME_PX := 20
const NAME_GAP := 16.0
const SWAP_SECONDS := 0.36
## 入れ替わるときの弧の高さ。大きくなるほうが手前を、小さくなるほうが奥を通る。
const ARC := 70.0
const SLIDE := 220.0
const LIFT := 5.0

var _portrait := false
var _now := 0
var _names := PackedStringArray()
var _vessels: Array[SealedVessel] = []
var _taps: Array[ShopPackTap] = []
var _tween: Tween


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func show_packs(packs: Array[PackDefinition], now: int, portrait: bool) -> void:
	_stop()
	_now = now
	_portrait = portrait
	_names.clear()
	for child in get_children():
		child.queue_free()
	_vessels.clear()
	_taps.clear()
	for pack in packs:
		var vessel := SealedVessel.new()
		add_child(vessel)
		vessel.show_pack(pack, PORTRAIT_TALL if portrait else TALL)
		_vessels.append(vessel)
		_names.append(pack.display_name)
	for i in _names.size() if not portrait else 0:
		var tap := ShopPackTap.new()
		tap.pressed.connect(_on_tapped.bind(i))
		tap.felt.connect(_lift.bind(i))
		add_child(tap)
		_taps.append(tap)
	for i in _vessels.size():
		_seat(i)
	_seat_taps()


func choose(index: int) -> void:
	if index == _now:
		return
	var before := _now
	_now = index
	_stop()
	_tween = create_tween().set_parallel(true)
	_tween.set_ease(Tween.EASE_IN_OUT).set_trans(Tween.TRANS_CUBIC)
	if _portrait:
		var way := signf(index - before)
		_tween.tween_method(_slide.bind(before, 0.0, -way), 0.0, 1.0, SWAP_SECONDS)
		_tween.tween_method(_slide.bind(index, way, 0.0), 0.0, 1.0, SWAP_SECONDS)
		return
	_vessels[index].move_to_front()
	for tap in _taps:
		tap.visible = false
		tap.move_to_front()
	for i in _vessels.size():
		var from := Vector3(_vessels[i].position.x, _vessels[i].position.y, _vessels[i].scale.x)
		_tween.tween_method(_cross.bind(i, from), 0.0, 1.0, SWAP_SECONDS)
	_tween.chain().tween_callback(_seat_taps)


## 選んでいる弾の器の範囲(画面の上)。
func vessel_rect() -> Rect2:
	var tall := PORTRAIT_TALL if _portrait else TALL
	var foot := PORTRAIT_FOOT if _portrait else FOOT
	var wide := tall * HourglassForms.BOX.x / HourglassForms.BOX.y
	return Rect2(foot - Vector2(wide * 0.5, tall), Vector2(wide, tall))


## 並びの中の場所。選んでいる弾は -1。
func _place_of(index: int) -> int:
	if index == _now:
		return -1
	return index if index < _now else index - 1


func _pitch() -> float:
	return minf(OTHER_PITCH, OTHER_ROOM / maxf(_vessels.size() - 1.0, 1.0))


## 足元(xy)と大きさ(z)。
func _spot(index: int) -> Vector3:
	if _portrait:
		return Vector3(PORTRAIT_FOOT.x, PORTRAIT_FOOT.y, 1.0)
	var place := _place_of(index)
	if place < 0:
		return Vector3(FOOT.x, FOOT.y, 1.0)
	return Vector3(OTHER_FOOT.x + place * _pitch(), OTHER_FOOT.y, _pitch() / TALL)


func _seat(index: int) -> void:
	var spot := _spot(index)
	_vessels[index].position = Vector2(spot.x, spot.y)
	_vessels[index].scale = Vector2.ONE * spot.z
	_vessels[index].modulate.a = 1.0
	_vessels[index].visible = not _portrait or index == _now


func _seat_taps() -> void:
	for i in _taps.size():
		_taps[i].visible = i != _now
		var spot := _spot(i)
		var wide := _pitch()
		var head := wide + NAME_GAP + NAME_PX
		_taps[i].position = Vector2(spot.x - wide * 0.5, spot.y - head)
		_taps[i].size = Vector2(wide, head)
		_taps[i].label = _names[i]
		_taps[i].queue_redraw()


func _cross(gone: float, index: int, from: Vector3) -> void:
	var to := _spot(index)
	var now := from.lerp(to, gone)
	var over := sin(gone * PI) * ARC * signf(from.x - to.x)
	_vessels[index].position = Vector2(now.x, now.y - absf(over) * (1.0 if over > 0.0 else 0.35))
	_vessels[index].scale = Vector2.ONE * now.z


func _slide(gone: float, index: int, from: float, to: float) -> void:
	var at := lerpf(from, to, gone)
	_vessels[index].visible = absf(at) < 1.0
	_vessels[index].position = PORTRAIT_FOOT + Vector2(at * SLIDE, 0.0)
	_vessels[index].modulate.a = 1.0 - absf(at)


func _lift(index: int) -> void:
	if index != _now and (_tween == null or not _tween.is_valid()):
		_vessels[index].position.y = _spot(index).y - LIFT * _taps[index].lift()


func _on_tapped(index: int) -> void:
	picked.emit(index)


func _stop() -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_tween = null
