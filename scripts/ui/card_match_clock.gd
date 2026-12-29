class_name CardMatchClock
extends RefCounted
## 対局の持ち時間まわり(GameDesign.md 5章・11章)を1箇所へ集める。
## `card_match_screen.gd` が1000行の上限に達したため切り出した(Architecture.md 11章)。
##
## **時計を持たない対局がある**(CPU戦・持ち時間を切ったルームマッチ)。その間 `clock` は
## null のままで、tick・送信への添付・相手の時間切れ監視のいずれもここで降りる。

## 相手の持ち時間が0になってから切断とみなすまでの猶予(GameDesign.md 5章・11章)。
const OPPONENT_TIMEOUT_GRACE := 20.0

var clock: MatchClock = null

var _screen: Control
var _opponent_wait := 0.0


func _init(screen: Control) -> void:
	_screen = screen


## 時計を作って最初の手番を始める。開始と復帰で同じ手順を踏むため1箇所へ寄せる。
func start() -> void:
	clock = MatchClock.new()
	clock.time_out.connect(_screen._on_local_timeout)
	start_turn()


func clear() -> void:
	clock = null
	_opponent_wait = 0.0
	if _screen._clock_dial != null:
		_screen._clock_dial.set_time(-1.0, MatchClock.DEFAULT_TURN_SECONDS, false)


func active() -> bool:
	return clock != null


func remaining(side: int) -> float:
	return clock.get_remaining(side) if clock != null else -1.0


## 相手の手に添えられた残り時間で上書きする(GameDesign.md 11章)。
func overwrite_foe(seconds: float) -> void:
	if clock != null:
		clock.remaining[MatchState.other_side(_screen.my_side)] = seconds


func tick(delta: float) -> void:
	var state: MatchState = _screen.state
	if clock == null or state == null or state.is_match_over():
		return
	clock.tick(delta)
	_watch_opponent_timeout(delta)
	refresh_bars()


## 手番の始まりに与える持ち時間。**時間切れを重ねても短くならない**(GameDesign.md 5章)。
func start_turn() -> void:
	var state: MatchState = _screen.state
	if clock == null or state == null or state.is_match_over():
		return
	clock.start_turn(state.current_turn)


## 1手番ぶんの持ち時間。残り時間が赤くなる境目(その半分)に使う。
func turn_seconds() -> float:
	return clock.turn_seconds if clock != null else MatchClock.DEFAULT_TURN_SECONDS


## 手番の板の時計(`MatchClockMark`)へ、いま手番の側の残り時間を渡す(GameDesign.md 9章)。
## 時計を持たない対局は `set_time(-1)` のまま「∞」を出す。
func refresh_bars() -> void:
	if clock == null:
		return
	var state: MatchState = _screen.state
	var is_my_turn: bool = state != null and state.current_turn == _screen.my_side
	var own_rem := clock.get_remaining(_screen.my_side)
	var active_side: int = state.current_turn if state != null else _screen.my_side
	var dial: MatchClockMark = _screen._clock_dial
	if dial != null:
		dial.set_time(clock.get_remaining(active_side), turn_seconds(), is_my_turn)
	var alert: CardMatchAlert = _screen.alert
	if alert != null:
		alert.remaining_seconds = own_rem
		alert.is_my_turn = is_my_turn


## 相手の持ち時間が0になっても申告が来ない場合、猶予を置いて待っている側の勝ちにする。
## **申告が届いている限り敗北にはしない**(GameDesign.md 11章)。ここに掛かるのは
## 「申告そのものが来ない=切断」の判定だけになる。
## 決着は**手として送る**。手元だけで終局させると、相手が生きていた場合に対局が食い違い、
## 復帰した相手も終わった対局へ戻れてしまう。
func _watch_opponent_timeout(delta: float) -> void:
	var foe := MatchState.other_side(_screen.my_side)
	if not clock.is_out(foe):
		_opponent_wait = 0.0
		return
	_opponent_wait += delta
	if _opponent_wait >= OPPONENT_TIMEOUT_GRACE:
		_opponent_wait = 0.0
		_screen._perform({"type": "timeout", "side": foe})
