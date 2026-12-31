class_name CardMatchFinale
extends RefCounted
## 決着の瞬間(GameDesign.md 9章「演出」、Architecture.md 10.10.3節)。
##
## `MatchState.match_ended` は手の適用の途中で出るため、そのまま結果の画面を出すと
## 最後の一撃がまだ渡っている最中に場面が替わる。**後始末(戦績・砂金・リプレイ)は
## 即座に済ませ、見せる側だけを手の演出が終わるまで持ち越す。**
##
## `card_match_screen.gd` が1000行の上限に近いため、ここへ切り出している。

## 見せ終えた後の締め。
enum Close { RESULT, PUZZLE, SOLO, TUTORIAL }

## 決着の一撃が当たった瞬間の時間の流れと、それを保つ実時間。
const IMPACT_TIME_SCALE := 0.25
const IMPACT_HOLD_SECONDS := 0.35
## 揺れを上限いっぱいにするための攻撃力(`CardMatchShake` の上限に必ず届く値)。
const IMPACT_SHAKE_POWER := 99
## 体力の溝が割れきってから結果の画面を出すまでの一呼吸。
const BREATH_SECONDS := 0.4

var _screen: Control
## 手の演出が終わるのを待っている終局。新しい対局へ移ったら見せない。
var _state: MatchState
var _pending := false
var _close := Close.RESULT
var _reward: MatchReward
## 時間を落とした対局。1局につき1度だけ落とす(貫通や余砂で当たりが続くため)。
var _slowed_state: MatchState


func _init(screen: Control) -> void:
	_screen = screen


## 終局した。操作しない対局(再生)は従来どおり盤面を合わせるだけ。
func on_match_ended() -> void:
	if not _screen.is_interactive():
		_screen.refresh()
		return
	_state = _screen.state
	_reward = null
	if _screen._puzzle != null and _screen._puzzle.active():
		# パズルは勝敗ではなく正誤で締める(GameDesign.md 24章)。リプレイも砂金も戦績も出さない。
		_close = Close.PUZZLE
	elif _screen._solo != null and _screen._solo.active():
		# ソロモードの報酬は `CardMatchSolo` が持つ(GameDesign.md 27章)。
		_close = Close.SOLO
	elif _screen._tutorial.continues():
		# 誘導対局の途中の盤面は、結果の画面も報酬も出さずに次の盤面へ続く(GameDesign.md 18章)。
		_close = Close.TUTORIAL
	else:
		_close = Close.RESULT
		_reward = _screen._outcome.finish(_screen._match_kind, _screen._own_deck)
	_pending = true
	# 演出を伴わない手(投了・疲労・時間切れ)は `on_strike_finished()` を経ないことがあるため、
	# 適用が済んだ後にも一度確かめる。
	_try_start.call_deferred()


## 攻撃・紋章の演出が終わった(`CardMatchScreen.on_strike_finished()` から)。
func on_actions_settled() -> void:
	_try_start()


## 攻撃・紋章が当たった瞬間。決着の一撃なら時間を落とし、盤面を上限いっぱいに揺らす。
func on_impact() -> void:
	var state: MatchState = _screen.state
	if state == null or not state.is_match_over() or not _screen.is_interactive():
		return
	if _slowed_state == state or _broken_sides().is_empty():
		return
	_slowed_state = state
	_screen.shake.hit(IMPACT_SHAKE_POWER)
	Engine.time_scale = IMPACT_TIME_SCALE
	await _screen.get_tree().create_timer(IMPACT_HOLD_SECONDS, true, false, true).timeout
	Engine.time_scale = 1.0


## 対局をまたいで残さない(`CardMatchReset`)。落とした時間の流れも戻す。
func reset() -> void:
	_pending = false
	_state = null
	_slowed_state = null
	Engine.time_scale = 1.0


func _try_start() -> void:
	if not _pending or _screen.state != _state or _screen.strike_busy():
		return
	_pending = false
	_screen.refresh()
	var broken := _broken_sides()
	for side in broken:
		_screen.bar_for(side).play_shatter()
	if not broken.is_empty():
		SoundBank.play(SoundBank.Sfx.VESSEL_SHATTER)
		var wait := SandGroove.break_seconds() + BREATH_SECONDS
		await _screen.get_tree().create_timer(wait).timeout
		if _screen.state != _state:
			return
	_show_close()


## HPが0になった側。投了や時間切れの連続で決まった対局では空になる。
func _broken_sides() -> Array[int]:
	var sides: Array[int] = []
	var state: MatchState = _screen.state
	for side in [MatchState.Side.A, MatchState.Side.B]:
		if state.hp[side] <= 0:
			sides.append(side)
	return sides


func _show_close() -> void:
	if _close == Close.TUTORIAL:
		_screen._tutorial.on_board_closed()
		return
	_screen.sound.play_result()
	match _close:
		Close.PUZZLE:
			_screen._puzzle.on_match_ended()
		Close.SOLO:
			_screen._solo.on_match_ended()
		_:
			_screen._result.show_for(_result_outcome())


func _result_outcome() -> CardMatchResult.Outcome:
	var outcome := CardMatchResult.Outcome.new()
	outcome.state = _state
	outcome.my_side = _screen.my_side
	outcome.decider = _screen.decider
	outcome.reward = _reward
	outcome.names = ["あなた", _screen.foe_bar.display_name]
	outcome.rules_hint = _screen._outcome.rules_hint
	outcome.rank = _screen._outcome.rank
	if _screen._tutorial.ran_this_match:
		outcome.next = CardMatchResult.Next.GATE
	elif _screen._match_kind == CurrencyRules.MatchKind.CPU:
		outcome.next = CardMatchResult.Next.REMATCH
		outcome.can_change_deck = _screen._cpu_settings != null
	elif _screen._match_kind == CurrencyRules.MatchKind.RANKED:
		outcome.next = CardMatchResult.Next.MATCHMAKING
		outcome.can_change_deck = true
	return outcome
