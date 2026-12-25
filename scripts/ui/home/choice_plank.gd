class_name ChoicePlank
extends SinkSlab
## 選ぶ画面の板1枚(GameDesign.md 9章)。上に立つ器が、選ぶ相手や遊びの違いを見せる。押すと器ごと沈む。

const HALF := 0.5
## 板の上の面の、奥行きの中ほど。
const FOOT_LIFT := 5.0
const FLAG_INSET := 16.0
## 2つ立てるときの間(器の高さに対する比)。
const APART := 0.72

var _vessels: Array[PlankVessel] = []
var _feet := Control.new()
var _mark := NextMark.new()


static func make_plank(title: String) -> ChoicePlank:
	var plank := ChoicePlank.new()
	plank.label = title
	plank.note_below = true
	plank.tracking = 2.0
	return plank


func _init() -> void:
	super()
	_feet.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_feet)
	add_child(_mark)
	felt.connect(_on_felt)


## 上に立てる器。`share` は上の部屋に残っている砂の割合。
func add_vessel(share := HALF) -> void:
	var vessel := PlankVessel.new(_sink.carry(), share)
	_vessels.append(vessel)
	_feet.add_child(vessel)


## `foot_x` は器の足元の中央(板の左端から)。2つ立てるときは左右へ並べる。
func stand(keys: Array[String], foot_x: float, height: float) -> void:
	for i in _vessels.size():
		var vessel := _vessels[i]
		vessel.visible = i < keys.size() and height > 0.0
		if not vessel.visible:
			continue
		var x := foot_x + (i - (_vessels.size() - 1) * 0.5) * height * APART
		vessel.position = Vector2(x, -FOOT_LIFT)
		vessel.rider.at = _share_of(x)
		vessel.stand(keys[i], height)


func point_here(on: bool, px: int) -> void:
	if on:
		# 札は板の面へ垂らす(上には器が立っている)。
		var drop := px * NextMark.FLAG_HALF * 2.0
		_mark.hang(Vector2.ZERO, size.x, Vector2(size.x - FLAG_INSET, drop), px)
	else:
		_mark.take_down()


func _on_felt() -> void:
	_feet.position.y = lift()
	_mark.edge_shown = 1.0 - slant()
	for vessel in _vessels:
		vessel.ride(_sink.tilt())
