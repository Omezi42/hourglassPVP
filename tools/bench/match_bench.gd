extends "res://tools/record_pv.gd"
## 対局画面の速さを測る盤面(Architecture.md 10.24節)。両者6体・手札5枚で、止まっているときと演出中の
## 1コマの長さを測り、結果をJSONで出す。Web版は `run_web_bench.py` が受け取る。
##
## 手元で動かす(--headless は付けない):
##   godot --path . res://tools/bench/match_bench.tscn

const FOES := ["hound", "vamp", "poison", "mirror", "tower", "bell"]
const MINE := ["lock", "dash", "sand", "phase", "shield"]
const HAND := ["hammer", "gust", "meteor", "sand", "tower"]
const ATTACK := 2
const HEALTH := 6
const MANA := 9
const WARM_UP_SECONDS := 4.0
const IDLE_SECONDS := 4.0
const STEP_SECONDS := 0.3
const SLOW_FRAME_MS := 50.0
const SLOW_FRAMES_SHOWN := 12
const MB := 1048576.0

var _result := {}
var _frames: PackedFloat32Array = []
var _measuring := false
var _last := 0
## いま起こしている手と、遅いコマがどの手で出たか。
var _title := ""
var _slow: Array[String] = []


class QuietOutcome:
	extends CardMatchOutcome

	func finish(_kind: int, _deck: Array) -> MatchReward:
		return MatchReward.new()


func _ready() -> void:
	if not OS.has_feature("web"):
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	var window := DisplayServer.window_get_size()
	var portrait := window.y > window.x
	ScreenOrientation.force_portrait_for_test(portrait)
	CardMatchLayout.choose(portrait)
	get_tree().root.content_scale_size = ScreenOrientation.base_size()
	_result["portrait"] = portrait
	await super._ready()


func _start_audio() -> void:
	AudioServer.set_bus_mute(0, true)


func _build_captions() -> void:
	pass


func _process(_delta: float) -> void:
	var now := Time.get_ticks_usec()
	if _measuring:
		var ms := (now - _last) / 1000.0
		_frames.append(ms)
		if ms > SLOW_FRAME_MS and _slow.size() < SLOW_FRAMES_SHOWN:
			_slow.append("%s:%d" % [_title, roundi(ms)])
	_last = now


func _run() -> void:
	await CardFaceArt.warm()
	await SandFigure.warm()
	_begin()
	match_screen.visible = true
	_set_up()
	await _wait(WARM_UP_SECONDS)
	_end("build")
	await _measure_idle("idle")
	_begin()
	await _act()
	_end("act")
	await _measure_idle("idle2")
	_finish()


func _set_up() -> void:
	match_screen.start_cpu_match(_deck(), _deck())
	match_screen._cpu = null
	match_screen._outcome = QuietOutcome.new(match_screen)
	match_screen._opening.stop()
	_quietly(match_screen._on_mulligan_confirmed.bind([]))
	# 前の場面を飛ばすと手札が透明のまま残り、描かないぶん軽く測れてしまう(Pitfalls.md)。
	match_screen._hand.fade(true, 0.0)
	_dress_hand(HAND)
	var state := match_screen.state
	var my := match_screen.my_side
	var foe := MatchState.other_side(my)
	for slot in FOES.size():
		_unit(foe, slot, FOES[slot], HEALTH, ATTACK)
	for slot in MINE.size():
		_unit(my, slot, MINE[slot], HEALTH, ATTACK)
	for side in [my, foe]:
		state.mana[side] = MANA
		state.max_mana[side] = MANA
	state.current_turn = my
	match_screen.apply_orientation(ScreenOrientation.is_portrait())
	match_screen.refresh()


## 攻撃・固有演出3枚・反転・ターン終了を、本物の手で続けて起こす。
func _act() -> void:
	var my := match_screen.my_side
	var foe := MatchState.other_side(my)
	var target := {"side": foe, "slot": 1}
	await _step("attack", MatchAction.attack(my, 1, 1))
	await _step("hammer", MatchAction.play(my, 0, MINE.size(), target))
	await _step("gust", MatchAction.cast(my, 0))
	await _step("flip", MatchAction.flip(my, 2))
	await _step("end_turn", MatchAction.end_turn(my))


func _step(title: String, action: Dictionary) -> void:
	_title = title
	match_screen.state.mana[match_screen.my_side] = MANA
	match_screen._perform(action)
	await _until_quiet()
	await _wait(STEP_SECONDS)


func _until_quiet() -> void:
	await get_tree().process_frame
	while match_screen.strike_busy():
		await get_tree().process_frame


func _measure_idle(key: String) -> void:
	_begin()
	await _wait(IDLE_SECONDS)
	_end(key)


func _begin() -> void:
	_frames.clear()
	_slow.clear()
	_last = Time.get_ticks_usec()
	_measuring = true


func _end(key: String) -> void:
	_measuring = false
	var sorted := _frames.duplicate()
	sorted.sort()
	_result[key] = {
		"frames": sorted.size(),
		"p50": snappedf(sorted[sorted.size() / 2], 0.1),
		"p95": snappedf(sorted[int(sorted.size() * 0.95)], 0.1),
		"max": snappedf(sorted[-1], 0.1),
		"over50": _slow.duplicate(),
	}


func _finish() -> void:
	_result["draw_calls"] = RenderingServer.get_rendering_info(
		RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME
	)
	_result["texture_mb"] = snappedf(
		RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED) / MB,
		0.1
	)
	var text := JSON.stringify(_result)
	print("BENCH ", text)
	if OS.has_feature("web"):
		JavaScriptBridge.eval("fetch('/result',{method:'POST',body:%s})" % JSON.stringify(text))
		return
	get_tree().quit()
