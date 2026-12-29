class_name CardMatchEffectStrike
extends RefCounted
## 設置効果・砂術・余砂が単体(砂時計1体、または相手プレイヤー)を狙う演出の進行役
## (GameDesign.md 9章)。`CardMatchStrike`(実際の攻撃)と同じ考え方で、**状態の解決
## (`MatchState`)は即座に済ませ、演出は結果を後から見せるだけにする**。紋章が対象へ
## 届くまで、被ダメージ・破壊・砂落ちの演出を持ち越す。
##
## 型(`CardEnums.EffectVisualStyle`)は紋章の動き方(`EmblemStrikeFx`)だけを変え、
## ここでは「当たった瞬間に何をするか」(揺れ・反転の演出)を型ごとに振り分ける。
##
## **紋章の出どころ(`CardEnums.EffectOrigin`)によって、飛ぶ絵と発射までの前置きが
## 変わる**(Architecture.md 4.0節)。UNITは盤面の駒の紋章がそのまま飛ぶ。SPELLは
## 手札から撃った砂術の絵を`spell_cast`から控えて使い、自分が撃ったものは構えた札(離した位置)から、
## それ以外(相手・リプレイ)は卓の中央へ札を大きく出して読ませてから(`CardSpellReveal`)飛ぶ。DEATHは破壊された駒の絵を墓地の末尾から引き、台座の銘板として残ってから
## 飛ぶ。
##
## `card_match_screen.gd` が1000行の上限に近いため、ここへ切り出している。

## `card` の効果の砂が動き出した。`quick` は、尺を詰めた2回目以降の演出。
signal launched(card: CardData, quick: bool)

## 効果がまだ届いていない枠。
var arrivals: CardMatchArrivals

var _screen: Control
var _fx: EmblemStrikeFx
## カードの演出(GameDesign.md 9章)。紋章の代わりに再生する。
var _signature: SignatureFxPlayer
## カードの演出が狙う対象の枠。`SignatureFxPlayer.hit(index)` の index で引く。
var _signature_targets: Array[Dictionary] = []
## 再生中のカードの演出の後に続ける演出(砂塵嵐に打たれたアンヴィルの被弾のように、
## 演出の最中に起きた効果)。打ち切らずに順に出す。
## {"move", "short", "entries", "style", "gen"}
var _signature_queue: Array[Dictionary] = []
## いま再生しているカードの演出。
var _signature_job: Dictionary = {}
## まだ終わっていないカードの演出(再生中・順番待ち・攻撃の着弾待ち)。持ち越した結果へ
## その枠を狙う演出の番号を付け、その演出の着弾で出す(後ろに並んだ演出の結果を、
## 前の演出の着弾で先に出さないため)。
var _open_jobs: Array[Dictionary] = []
var _issued := 0
## この対局で一度出したカードの演出(カード id)。2回目以降は短縮版にする。
var _seen: Dictionary = {}
var _armed := false
## いま組んでいる演出の型。`_on_impact()` が「打撃だけ揺らす」判断に使う。
var _style := CardEnums.EffectVisualStyle.STRIKE
## いま組んでいる紋章の出どころ。`is_death_origin()` の判定に使う。
var _origin := CardEnums.EffectOrigin.UNIT
var _origin_side := MatchState.Side.A
var _origin_slot := -1
## 当たる瞬間まで持ち越す被ダメージ。{"side":..., "slot":..., "amount":..., "gen":...}
var _damage: Array[Dictionary] = []
## 当たる瞬間まで持ち越すターン終了の1粒(砂嵐・ラトル・ドリップ等)と、
## 効果で上へ戻る砂(巻き戻し・時間停止等。`raise` が true)。
## {"side":..., "slot":..., "raise": bool, "gen":...}
var _ticks: Array[Dictionary] = []
## 当たる瞬間まで持ち越す効果の反転(SPIN)。効果の反転は `unit_flipped` を出さないため、
## ここで `CardUnitFx.play_flip()` を呼ぶ。{"side":..., "slot":..., "gen":...}
var _spins: Array[Dictionary] = []
## 撃った直近の砂術(GameDesign.md 6章)。出どころが盤面に無いため、
## `spell_cast` から発動元の紋章を控えておく(side → CardData)。
var _last_spell: Dictionary = {}
## 自分がドラッグで撃つ直前に控えた紋章の出どころ(side → 画面のlocal座標)。
var _noted_origin: Dictionary = {}
## いま撃たれた砂術の紋章の出どころ(side → 画面のlocal座標)。
var _spell_origin: Dictionary = {}
var _reveal: CardSpellReveal
## 攻撃(`CardMatchStrike`)の演出中に効果が届いた場合、紋章の発射そのものを
## 着弾まで持ち越す(Architecture.md 4.0節)。
var _pending: Array[Callable] = []
## カードの演出の前の溜めを見せている間。次の演出はその後へ並べる。
var _winding := false


func _init(screen: Control) -> void:
	_screen = screen
	arrivals = CardMatchArrivals.new(screen)
	_fx = EmblemStrikeFx.new()
	screen.add_child(_fx)
	_fx.impact.connect(_on_impact)
	_fx.finished.connect(_on_finished)
	_signature = SignatureFxPlayer.new()
	screen.add_child(_signature)
	_signature.hit.connect(_on_signature_hit)
	_signature.impact.connect(_on_signature_impact)
	_signature.finished.connect(_on_signature_finished)
	_reveal = CardSpellReveal.new()
	screen.add_child(_reveal)
	_reveal.finished.connect(flush)


## `MatchState` のシグナルへまとめて接続する(`CardMatchSound`/`CardMatchEffects` と
## 同じ流儀)。`card_match_screen.gd` の行数を増やさないための切り出し。
func watch(state: MatchState) -> void:
	_seen.clear()
	_signature_queue.clear()
	_winding = false
	_open_jobs.clear()
	arrivals.clear()
	state.effect_struck.connect(on_effect_struck)
	state.effect_struck_many.connect(on_effect_struck_many)
	state.spell_cast.connect(_on_spell_cast)
	state.unit_raised.connect(on_unit_raised)
	state.flip_trigger_echoed.connect(_on_flip_trigger_echoed)


## 演出中かどうか。攻撃と同じく盤面の再同期を遅らせるのに使う
## (`CardMatchScreen.strike_busy()` がこれも見る)。
func busy() -> bool:
	return _armed


## 破壊の余砂(GameDesign.md 9章):砕けた駒自身から効果が発火した場合、
## `CardMatchEffects` が崩落の演出を持ち越さず即座に出すための問い合わせ。
func is_death_origin(side: int, slot: int) -> bool:
	return (
		_armed
		and _origin == CardEnums.EffectOrigin.DEATH
		and _origin_side == side
		and _origin_slot == slot
	)


## 自分が砂術を撃つ直前に、紋章の出どころ(その札の位置)を控える(`CardMatchScreen._apply()`)。
func note_spell_origin(side: int, at: Vector2) -> void:
	_noted_origin[side] = at


## 相手の砂術を開いて見せる演出(音が節目を受ける)。
func reveal_fx() -> CardSpellReveal:
	return _reveal


## 砂粒と跡の道具を受け取る(`CardMatchArrange`)。
func use_stage(stage: SandStage) -> void:
	_fx.stage = stage
	_signature.stage = stage
	_reveal.stage = stage


func _on_spell_cast(side: int, card: CardData) -> void:
	_last_spell[side] = card
	if _noted_origin.has(side):
		_spell_origin[side] = _noted_origin[side]
		_noted_origin.erase(side)
		return
	var center: Vector2 = _screen.layout.reveal_center
	_spell_origin[side] = center
	_reveal.play(card, center, _screen.layout.hand_scale)


## 前の対局の札と、届くのを待たせている枠を残さない(`CardMatchReset`)。
func reset_reveal() -> void:
	_noted_origin.clear()
	arrivals.clear()
	_reveal.stop()


## `MatchState.effect_struck` を受ける。効果の解決(ダメージ・破壊・反転の適用)は
## `CardEffectResolver` が既に済ませているため、ここでは演出だけを組む。
## `target_slot` が -1 なら相手プレイヤーそのものを狙う(GameDesign.md 9章)。
func on_effect_struck(
	source_side: int, source_slot: int, target_side: int, target_slot: int, style: int, origin: int
) -> void:
	var card := _source_card(source_side, source_slot, origin)
	if card == null or card.emblem == null:
		return
	_arm(source_side, source_slot, origin, style)
	var from := _origin_position(source_side, source_slot, origin)
	var entries := [{"side": target_side, "slot": target_slot}]
	if _play_signature(card, from, entries):
		return
	_hold_spins(entries, -1)
	arrivals.hold(entries + _origin_entry(), CardMatchArrivals.EMBLEM)
	_queue(_after_windup(_send_shadows.bind(card, from, entries, style, origin)))


## 盤面の駒から起きたドロー(`MatchState.effect_drawn`。GameDesign.md 9章)。カードの演出を
## 持っていれば静止の型として組み、自分のHPの器を狙って再生して true を返す。持たなければ
## `CardMatchEffects` がその駒の足元へ波紋を添える。
func play_drawn(side: int, slot: int) -> bool:
	var unit := CardEnums.EffectOrigin.UNIT
	var card := _source_card(side, slot, unit)
	if card == null or SignatureLibrary.effect(card) == null:
		return false
	_arm(side, slot, unit, CardEnums.EffectVisualStyle.PULSE)
	_play_signature(card, _origin_position(side, slot, unit), [{"side": side, "slot": -1}])
	return true


## `MatchState.effect_struck_many` を受ける。全体に効く効果(スイープ・レガシー等)が
## 対象の数だけ同時に紋章を飛ばす(GameDesign.md 9章)。`_on_impact()` は元々 `_damage`
## を配列として持ち越す形になっており、複数のヒットもそのまま捌ける。
func on_effect_struck_many(
	source_side: int, source_slot: int, targets: Array, style: int, origin: int
) -> void:
	if targets.is_empty():
		return
	var card := _source_card(source_side, source_slot, origin)
	if card == null or card.emblem == null:
		return
	_arm(source_side, source_slot, origin, style)
	var from := _origin_position(source_side, source_slot, origin)
	if _play_signature(card, from, targets):
		return
	_hold_spins(targets, -1)
	arrivals.hold(targets + _origin_entry(), CardMatchArrivals.EMBLEM)
	_queue(_after_windup(_send_shadows.bind(card, from, targets, style, origin)))


## 影を対象の数だけ送り出す。駒から出る影は、溜めで起き上がった高さから飛び始める。
func _send_shadows(card: CardData, from: Vector2, targets: Array, style: int, origin: int) -> void:
	launched.emit(card, false)
	var start := from
	if origin == CardEnums.EffectOrigin.UNIT and _origin_slot >= 0:
		start = UnitWindupFx.top_of(_screen.view_at(_origin_side, _origin_slot), from)
	var flights: Array[EmblemStrikeFx.Flight] = []
	for entry: Dictionary in targets:
		var flight := EmblemStrikeFx.Flight.new()
		flight.from = start
		flight.to = _target_position(entry["side"], entry["slot"])
		if entry["slot"] >= 0:
			var view: CardView = _screen.view_at(entry["side"], entry["slot"])
			flight.foot = view.motion.foot()
			flight.zoom = view.base_scale
		flights.append(flight)
	_fx.play(card, flights, style, origin)


## 反転トリガーの2回目の直前(マエストロ。GameDesign.md 9章)。合図の演出を効果の列へ挟む。
## 先に開いている演出はまとめの対象から外す——同じ駒から同じ効果が同じフレームに2回届くと、
## 2回目が1回目へまとめられて見えなくなるため。
func _on_flip_trigger_echoed(side: int, maestro_slot: int, unit_slot: int) -> void:
	for job: Dictionary in _open_jobs:
		job["frame"] = -1
	var unit := CardEnums.EffectOrigin.UNIT
	var card := _source_card(side, maestro_slot, unit)
	if card == null or SignatureLibrary.effect(card) == null:
		return
	_arm(side, maestro_slot, unit, CardEnums.EffectVisualStyle.PULSE)
	_play_signature(
		card, _origin_position(side, maestro_slot, unit), [{"side": side, "slot": unit_slot}]
	)


## カードの演出を持っていれば紋章の代わりに再生して true を返す。
func _play_signature(card: CardData, from: Vector2, targets: Array) -> bool:
	var move := SignatureLibrary.effect(card)
	if move == null:
		return false
	if _merges_into_open_job(card, targets):
		return true
	var entries: Array[Dictionary] = []
	var zoom := 1.0
	if _origin_slot >= 0 and _origin != CardEnums.EffectOrigin.SPELL:
		var origin_view: CardView = _screen.view_at(_origin_side, _origin_slot)
		zoom = origin_view.base_scale
		# 足元は `SandMove` が駒の中心から引くので、余砂でも中心を渡す
		from = CardFlipBeam.unit_center(origin_view)
	move.place(from, zoom, _screen.layout.table_rect.position.y)
	move.style = _style
	move.owner = _origin_side
	move.grave_spells = CardCastRules.grave_spell_count(_screen.state, _origin_side)
	var foe_side := MatchState.other_side(_origin_side)
	for slot in MatchState.BOARD_SIZE:
		if _screen.state.board[foe_side][slot] != null:
			move.foes.append(CardFlipBeam.unit_center(_screen.view_at(foe_side, slot)))
	for entry: Dictionary in targets:
		entries.append({"side": entry["side"], "slot": entry["slot"]})
		move.targets.append(_target_position(entry["side"], entry["slot"]))
		move.feet.append(_target_foot(entry["side"], entry["slot"]))
	_issued += 1
	var job := {
		"move": move,
		"short": _seen.has(card.id),
		"entries": entries,
		"style": _style,
		"gen": _issued,
		"card": card.id,
		"data": card,
		"frame": Engine.get_process_frames(),
		"source": _origin_view(),
	}
	_seen[card.id] = true
	_open_jobs.append(job)
	_hold_spins(entries, _issued)
	arrivals.hold(entries + _origin_entry(), _issued)
	_queue(_start_signature.bind(job))
	return true


## 1枚が同じ対象へ同じ型の効果を続けて起こした(ひとつまみの砂を落とす+攻撃力+1など)なら、
## 先に組んだ演出1回にまとめる(GameDesign.md 9章)。続けて起きた効果は同じフレームで届くため、
## 同じフレームに組んだ演出だけを見る。結果は `_gen_for()` がその演出の番号を付けて着弾で出す。
func _merges_into_open_job(card: CardData, targets: Array) -> bool:
	var frame := Engine.get_process_frames()
	for job: Dictionary in _open_jobs:
		if job["card"] != card.id or job["style"] != _style or job["frame"] != frame:
			continue
		var entries: Array = job["entries"]
		if entries.size() != targets.size():
			continue
		var same := true
		for i in range(entries.size()):
			if entries[i]["side"] != targets[i]["side"] or entries[i]["slot"] != targets[i]["slot"]:
				same = false
				break
		if same:
			return true
	return false


## 反転(SPIN)の効果なら、対象の駒を返す演出を着弾まで持ち越す。`gen` が負なら紋章
## (`_gen_for()` で番号を引く)。プレイヤーを狙う反転(HPの反転)は駒を持たない。
func _hold_spins(entries: Array, gen: int) -> void:
	if _style != CardEnums.EffectVisualStyle.SPIN:
		return
	for entry: Dictionary in entries:
		if entry["slot"] < 0:
			continue
		var board_unit: CardInstance = _screen.state.board[entry["side"]][entry["slot"]]
		_screen.view_at(entry["side"], entry["slot"]).stats.hold(board_unit)
		var tag := gen if gen >= 0 else _gen_for(entry["side"], entry["slot"])
		_spins.append({"side": entry["side"], "slot": entry["slot"], "gen": tag})


func _start_signature(job: Dictionary) -> void:
	if _signature.is_playing() or _winding:
		_signature_queue.append(job)
		return
	if job["source"] != null and not job.get("wound", false):
		job["wound"] = true
		var wait := UnitWindupFx.play(job["source"], SignatureFxPlayer.rate(job["short"]), false)
		if wait > 0.0:
			_winding = true
			_after(wait, _end_windup.bind(job))
			return
	_signature_job = job
	_signature_targets = job["entries"]
	if not SignatureFxPlayer.voices(job["move"], job["short"]):
		launched.emit(job["data"], job["short"])
	_signature.play(job["move"], job["short"])


func _end_windup(job: Dictionary) -> void:
	_winding = false
	_start_signature(job)


## 効果の出どころが場の駒なら、その枠。自分を変える効果(ミミックなど)が、演出の終わりまで先に見えないようにする。
func _origin_entry() -> Array:
	if _origin != CardEnums.EffectOrigin.UNIT or _origin_slot < 0:
		return []
	return [{"side": _origin_side, "slot": _origin_slot}]


## 効果の出どころが場の駒なら、その駒(溜めを見せる相手)。
func _origin_view() -> CardView:
	if _origin != CardEnums.EffectOrigin.UNIT or _origin_slot < 0:
		return null
	return _screen.view_at(_origin_side, _origin_slot)


func _on_signature_impact() -> void:
	_style = _signature_job["style"]
	_on_impact(_signature_job["gen"])


func _on_signature_finished() -> void:
	_open_jobs.erase(_signature_job)
	arrivals.land_all(_signature_job["gen"], SignatureFxPlayer.rate(_signature_job["short"]))
	if _signature_queue.is_empty():
		_on_finished()
		return
	_start_signature(_signature_queue.pop_front())


## 看板の演出が対象へ順に届いた(波紋・砂の帯)。その対象の砂の飛散と砂の動きだけを
## 先に出し、揺れ・破壊・効果音は最後の `_on_impact()` でまとめて出す。
func _on_signature_hit(index: int) -> void:
	if index >= _signature_targets.size():
		return
	var target: Dictionary = _signature_targets[index]
	# プレイヤー(HPの器)を狙う演出は駒の砂を散らさない。HPは `_on_impact()` で合わせる。
	if target["slot"] < 0:
		return
	var view: CardView = _screen.view_at(target["side"], target["slot"])
	if view == null:
		return
	var gen: int = _signature_job["gen"]
	_flip_views(_take_at(_spins, target["side"], target["slot"], gen))
	var hits := _take_at(_damage, target["side"], target["slot"], gen)
	var ticks := _take_at(_ticks, target["side"], target["slot"], gen)
	for hit in hits:
		view.motion.play_shatter(hit["amount"])
	for tick in ticks:
		_play_tick(view, tick)
	# 砂を落とす・攻撃力を変える効果は持ち越しを積まない。数字と砂だけをその場で合わせる。
	if hits.is_empty() and ticks.is_empty():
		view.stats.catch_up()
	arrivals.land(
		target["side"], target["slot"], gen, SignatureFxPlayer.rate(_signature_job["short"])
	)


func _arm(source_side: int, source_slot: int, origin: int, style: int) -> void:
	_armed = true
	_style = style
	_origin = origin
	_origin_side = source_side
	_origin_slot = source_slot


## 攻撃(`CardMatchStrike`)の演出中は、紋章の発射そのものを着弾まで持ち越す
## (Architecture.md 4.0節「砕けた駒の余砂は、崩落を先に見せてから銘板が飛ぶ」)。
func _queue(step: Callable) -> void:
	if _screen._strike.busy() or _reveal.busy() or _screen.effects.placing():
		_pending.append(step)
		return
	step.call()


## 駒から出る効果なら、溜め(`UnitWindupFx`)を見せてから `step` を始める(GameDesign.md 9章)。
func _after_windup(step: Callable) -> Callable:
	if _origin != CardEnums.EffectOrigin.UNIT or _origin_slot < 0:
		return step
	var side := _origin_side
	var slot := _origin_slot
	return func() -> void:
		var wait := UnitWindupFx.play(_screen.view_at(side, slot))
		if wait <= 0.0:
			step.call()
			return
		_after(wait, step)


## `seconds` 後に `step` を呼ぶ。早送り(`CardMatchFastForward`)が終わりまで進められるよう Tween で待つ。
func _after(seconds: float, step: Callable) -> void:
	var tween := _screen.create_tween()
	tween.tween_interval(seconds)
	tween.tween_callback(step)


## 持ち越していた紋章の発射をまとめて始める。`CardMatchStrike._on_impact()` が
## `effects.flush()` の直後に呼ぶ。
func flush() -> void:
	var pending := _pending.duplicate()
	_pending.clear()
	for step in pending:
		step.call()


## 攻撃と同じく、紋章が当たるまで被ダメージの砂の飛散を持ち越す
## (`CardMatchStrike.on_unit_damaged()` から呼ぶ)。
func hold_damage(side: int, slot: int, amount: int) -> void:
	_damage.append({"side": side, "slot": slot, "amount": amount, "gen": _gen_for(side, slot)})


## ターン終了の1粒(砂嵐・ラトル・ドリップ等)も、紋章が当たるまで持ち越す
## (`CardMatchStrike.on_unit_ticked()` から呼ぶ)。以前は紋章が届く前に砂が流れていた。
func hold_tick(side: int, slot: int) -> void:
	_ticks.append({"side": side, "slot": slot, "raise": false, "gen": _gen_for(side, slot)})


## 効果で砂が上へ戻った(`MatchState.unit_raised`。GameDesign.md 6章)。落砂の逆向きの
## 流れとして描き、紋章が当たるまで持ち越す。**落砂・被ダメージと同じシグナルに
## 相乗りさせない**(取り違えるとルールを誤解する。GameDesign.md 9章)。
func on_unit_raised(side: int, slot: int, _amount: int) -> void:
	if _armed:
		_ticks.append({"side": side, "slot": slot, "raise": true, "gen": _gen_for(side, slot)})
		return
	var view: CardView = _screen.view_at(side, slot)
	if view != null:
		view.motion.play_raise()


## 紋章が対象へ届いた瞬間。持ち越していた演出(被ダメージ・砂落ち・反転)を
## まとめて出す。**盤面の揺れは「打撃」だけ**(恵与・払拭・反転はそれぞれの
## 演出自体が当たりの手応えを持つため、重ねて揺らすと騒がしくなる)。
## `upto` を渡したカードの演出の着弾では、その番号までに持ち越した結果だけを出す。
func _on_impact(upto := -1) -> void:
	_screen.refresh_bars()
	_screen.sound.flush()
	_screen.effects.flush()
	var damage := _take(_damage, upto)
	if _style == CardEnums.EffectVisualStyle.STRIKE:
		# 破壊だけの効果(`DESTROY_UNIT`)は `unit_damaged` を伴わないため、
		# 量を持たないときは控えめな既定値で揺らす。
		var power: int = damage[0]["amount"] if not damage.is_empty() else 4
		_screen.shake.hit(power)
	for hit in damage:
		var view: CardView = _screen.view_at(hit["side"], hit["slot"])
		if view != null:
			view.motion.play_shatter(hit["amount"])
	for tick in _take(_ticks, upto):
		var view: CardView = _screen.view_at(tick["side"], tick["slot"])
		if view != null:
			_play_tick(view, tick)
	_flip_views(_take(_spins, upto))
	if upto < 0:
		arrivals.land_all(CardMatchArrivals.EMBLEM, SignatureFxPlayer.rate(false))
	_screen.finale.on_impact()


func _play_tick(view: CardView, tick: Dictionary) -> void:
	if tick["raise"]:
		view.motion.play_raise()
	else:
		view.motion.play_drop()


## 持ち越す結果の番号。その枠を狙うまだ終わっていない演出のうち最も新しいものの番号で、
## どれにも当たらなければ0(次の着弾で出す)。
func _gen_for(side: int, slot: int) -> int:
	for i in range(_open_jobs.size() - 1, -1, -1):
		for entry: Dictionary in _open_jobs[i]["entries"]:
			if entry["side"] == side and entry["slot"] == slot:
				return _open_jobs[i]["gen"]
	return 0


## `pending` から番号が `upto` 以下のもの(`upto` が負ならすべて)を抜き出して返す。
func _take(pending: Array[Dictionary], upto: int) -> Array[Dictionary]:
	var taken: Array[Dictionary] = []
	var rest: Array[Dictionary] = []
	for entry in pending:
		if upto < 0 or entry["gen"] <= upto:
			taken.append(entry)
		else:
			rest.append(entry)
	pending.assign(rest)
	return taken


## `pending` から枠 (`side`, `slot`) かつ番号が `upto` 以下のものを抜き出して返す。
func _take_at(pending: Array[Dictionary], side: int, slot: int, upto: int) -> Array[Dictionary]:
	var taken: Array[Dictionary] = []
	var rest: Array[Dictionary] = []
	for entry in pending:
		if entry["side"] == side and entry["slot"] == slot and entry["gen"] <= upto:
			taken.append(entry)
		else:
			rest.append(entry)
	pending.assign(rest)
	return taken


func _flip_views(spins: Array[Dictionary]) -> void:
	for spin in spins:
		var view: CardView = _screen.view_at(spin["side"], spin["slot"])
		if view != null:
			view.motion.play_flip()


func _on_finished() -> void:
	_armed = false
	arrivals.clear()
	_screen.on_strike_finished()


## 紋章として飛ばすカードを、出どころの型から引く(Architecture.md 4.0節)。
func _source_card(source_side: int, source_slot: int, origin: int) -> CardData:
	match origin:
		CardEnums.EffectOrigin.SPELL:
			return _last_spell.get(source_side)
		CardEnums.EffectOrigin.DEATH:
			var pile: Array = _screen.state.graveyard[source_side]
			return pile.back() if not pile.is_empty() else null
	if source_slot < 0:
		return null
	var unit: CardInstance = _screen.state.board[source_side][source_slot]
	return unit.data if unit != null else null


## 紋章が飛び始める位置。UNITは駒の中心、SPELLは構えた札か卓の中央(`_on_spell_cast()`)、DEATHは
## 砕けた台座の銘板の位置(Architecture.md 4.0節の表)。
func _origin_position(source_side: int, source_slot: int, origin: int) -> Vector2:
	match origin:
		CardEnums.EffectOrigin.SPELL:
			if _spell_origin.has(source_side):
				return _spell_origin[source_side]
			var bar: MatchInfoBand = _screen.bar_for(source_side)
			return bar.position + bar.size * 0.5
		CardEnums.EffectOrigin.DEATH:
			return _screen.view_at(source_side, source_slot).motion.foot()
	return CardFlipBeam.unit_center(_screen.view_at(source_side, source_slot))


## 対象の足元。体力の溝を狙うときは `Vector2.INF`。
func _target_foot(target_side: int, target_slot: int) -> Vector2:
	if target_slot < 0:
		return Vector2.INF
	return _screen.view_at(target_side, target_slot).motion.foot()


func _target_position(target_side: int, target_slot: int) -> Vector2:
	return (
		_screen._geometry.hp_bar_center(target_side)
		if target_slot < 0
		else CardFlipBeam.unit_center(_screen.view_at(target_side, target_slot))
	)
