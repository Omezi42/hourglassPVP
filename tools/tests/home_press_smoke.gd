extends "res://tools/tests/press_smoke.gd"
## 本物のホームの板「対戦する」を押し込み、沈む・傾きが付いてくる・外へずらすとやめる・離すと1回だけ進む・
## 途中で隠れたり押せなくなったりしても平らに戻ることを確かめる。

## 板の中の割合の位置。字の上・右の端の近く・板の外。
const LEFT := Vector2(0.16, 0.5)
const RIGHT := Vector2(0.9, 0.5)
const OUTSIDE := Vector2(0.4, -1.3)

var _home: HomeScreen
var _plank: HomePlank
var _box: Rect2
var _started := 0


func _check() -> void:
	_home = HomeScreen.new()
	_stage.add_child(_home)
	_home.settle()
	_plank = _home._plank
	_box = _home._layout.plank
	_home.battle_requested.connect(func() -> void: _started += 1)
	await process_frame
	await _check_follow()
	await _check_fire()
	await _check_cut_short()
	_home.queue_free()
	await process_frame


func _check_follow() -> void:
	_started = 0
	var glass := _home._glass.position.y
	_button(_box, LEFT, true)
	await _until(func() -> bool: return _plank._sink.share() > NEARLY, "押しても沈まない")
	_expect(_plank.rotation < 0.0, "左を押しても、左が深く沈まない")
	_expect(_home._glass.position.y > glass, "上に立つ砂時計が、板と一緒に沈まない")
	_move(_box, RIGHT)
	await _until(func() -> bool: return _plank.rotation > 0.0, "傾きが指に付いてこない")
	_move(_box, OUTSIDE)
	await _until(func() -> bool: return _plank._sink.share() < 1.0 - NEARLY, "外へずらしても浮き上がらない")
	_button(_box, OUTSIDE, false)
	await _until(_at_rest, "やめた後、平らに戻らない")
	_expect(_started == 0, "外で離したのに始まる")
	_expect(absf(_home._glass.position.y - glass) < SAME, "やめた後、砂時計が元の高さへ戻らない")


func _check_fire() -> void:
	_started = 0
	_button(_box, LEFT, true)
	await process_frame
	_button(_box, LEFT, false)
	_expect(_started == 1, "短く押して離しても、1回だけ始まらない(%d回)" % _started)
	await _until(_at_rest, "離した後、平らに戻らない")
	_expect(_plank.reach == Vector2.ZERO, "離した後も、押せる範囲が広いまま")


func _check_cut_short() -> void:
	_started = 0
	_button(_box, LEFT, true)
	await _until(func() -> bool: return _plank._sink.share() > NEARLY, "2度目に押しても沈まない")
	_home.visible = false
	_expect(_at_rest(), "隠れても平らに戻らない")
	_home.visible = true
	_button(_box, LEFT, false)
	_started = 0
	_button(_box, LEFT, true)
	await _until(func() -> bool: return _plank._sink.share() > NEARLY, "隠れた後に押しても沈まない")
	_plank.disabled = true
	await _until(_at_rest, "押せなくなっても平らに戻らない")
	_button(_box, LEFT, false)
	_expect(_started == 0, "押せなくなったのに始まる")
	_plank.disabled = false


func _at_rest() -> bool:
	return _is_flat(_plank, _box)
