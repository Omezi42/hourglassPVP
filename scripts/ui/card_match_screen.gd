class_name CardMatchScreen
extends Control
## v5.0の対局画面(GameDesign.md 9章「対局画面」)。
## 上から「相手の情報帯 / 相手の場6枠 / 自分の場6枠 / 自分の情報帯 / 自分の手札」。
##
## 子はすべてコード描画のControl(`CardView`/`PlayerInfoBar`)で、Inspectorから
## 編集する値を持たないため、.tscn を作らずこの1クラスで組み立てている。

signal back_pressed
signal matchmaking_pressed
## 誘導対局の結果パネルの「遠征へ」(GameDesign.md 18章)。
signal expedition_pressed
## 初めてのCPU戦の敗北で出す、ルール画面への導線(GameDesign.md 9章)。
signal rules_pressed

var state: MatchState
## 自分の側。CPU戦・オンラインでは固定する。
var my_side: int = MatchState.Side.A
## 音を出さない対局(能力の実演。GameDesign.md 9章)。BGMを切り替えず、効果音も鳴らさない。
var silent := false
## いま選んでいるものと相手の情報帯。切り出した進行役(`CardMatchTargets` 等)から読む。
var selection: CardMatchSelection:
	get:
		return _selection
var foe_bar: PlayerInfoBar:
	get:
		return _foe_bar
## 持ち時間の焦燥演出。残り時間は時計の進行役(`CardMatchClock`)が書き込む。
var alert: CardMatchAlert:
	get:
		return _alert
## リーサルパズルの進行(GameDesign.md 24章)。1問を始めるのはこれを通す。
var puzzle: CardMatchPuzzle:
	get:
		return _puzzle
## ソロモードの進行(GameDesign.md 27章)。ステージを1つ始めるのはこれを通す。
## 盤面と手札を押す操作の受け口(`CardMatchBuild` がシグナルへ接続する)。
var touch: CardMatchTouch:
	get:
		return _touch

var solo: CardMatchSolo:
	get:
		return _solo
## 対局中の効果音。攻撃の演出が当たった瞬間に持ち越した音を出すため、進行役から引く。
var sound: CardMatchSound:
	get:
		return _sound
## 操作を受け付ける対局かどうか(再生モードでは false)。
var interactive: bool:
	get:
		return _interactive
## 攻撃以外の演出。攻撃が当たった瞬間に持ち越したぶんを出すため、進行役から引く。
var clocks: CardMatchClock:
	get:
		return _clocks
var effects: CardMatchEffects:
	get:
		return _effects
## 盤面へ伸びる光の筋。反転と設置効果が共有する。
var beam: CardFlipBeam:
	get:
		return _flip_beam
## 攻撃ドラッグの矢印(GameDesign.md 9章「対局画面の手触り」)。
var drag_arrow: CardDragArrow:
	get:
		return _drag_arrow
## 設置効果が単体を狙うダメージ/破壊の演出(紋章が飛ぶ一撃。GameDesign.md 9章)。
## `CardMatchStrike.on_unit_damaged()` が持ち越し先を判断するために読む。
var effect_strike: CardMatchEffectStrike:
	get:
		return _effect_strike
## 決着の瞬間。攻撃・紋章の進行役が当たった瞬間に呼ぶ。
var finale: CardMatchFinale:
	get:
		return _finale
## 当たった瞬間の盤面の揺れ。攻撃の進行役から呼ぶ。
var shake: CardMatchShake:
	get:
		return _shake

## いまの向きの座標の組(Architecture.md 4.7節)。切り出した進行役は関数の中から読む。
var layout: CardMatchLayout:
	get:
		return CardMatchLayout.current()

var _foe_bar: PlayerInfoBar
## 卓。プレイマットを敷き替えるために持つ(GameDesign.md 9章)。
var _table: BoardTable
var _own_bar: PlayerInfoBar
var _foe_slots: Array[CardView] = []
var _own_slots: Array[CardView] = []
var _hand_views: Array[CardView] = []
var _flip_button: Button
var _flip_fold: ButtonFold
var _coin_button: Button
var _end_turn_button: Button
var _selection := CardMatchSelection.new()
var _cpu: CardCpuStrategy = null
var _cpu_timer: Timer
var _online: OnlineMatch = null
var _setup: OnlineSetup = null
## オンライン対戦の相手の段位とデッキの主な弾(`FoeStanding.note()`)。対局開始の幕の相手の名前へ添える。
var _foe_note: Dictionary = {}
var _client: FirestoreClient = null
var _match_id := ""
var _replay: CardMatchReplay = null
var _interactive := true
## 「対局開始」の幕(GameDesign.md 9章)をまだ出していないか。対局ごとに立て直す。
var _match_start_pending := false
var _mulligan: CardMatchMulligan
var _detail: CardMatchDetail
var _own_deck: Array = []
var _tutorial: CardMatchTutorial
var _keep_deck_order := false
var _outcome: CardMatchOutcome
var _match_kind: CurrencyRules.MatchKind = CurrencyRules.MatchKind.NONE
## CPU戦の設定(GameDesign.md 13章)。設定を通らない対局では null。
var _cpu_settings: CpuMatchSettings
var _clocks: CardMatchClock
## 対局を始めた時刻(1局の時間。GameDesign.md 22章)。
var _started_msec := 0
var _log: CardMatchLog
var _result: CardMatchResult
var _pile: CardPileViewer
var _log_button: Button
var _flip_beam: CardFlipBeam
var _drag_arrow: CardDragArrow
## 対象を取る砂術を構えた札と矢印(GameDesign.md 9章「砂術」)。
var _spell_aim: CardSpellAim
var _strike: CardMatchStrike
var _effect_strike: CardMatchEffectStrike
var _shake := CardMatchShake.new()
var _finale: CardMatchFinale
var _sound: CardMatchSound
var _effects: CardMatchEffects
var _targets: CardMatchTargets
## 砂術を撃つ段取り。CardMatchTargets が対象の側を引くためにも読む。
var _spell: CardMatchSpell
## 砂術をドラッグして撃つ操作。
var _spell_drag: CardMatchSpellDrag
## 設置効果の対象選択の段取り(GameDesign.md 9章)。
var _effect_target: CardMatchEffectTarget
## 反転権(GameDesign.md 2章)の段取り。
var _flip_right: CardMatchFlipRight
var _feed: CardMatchTurnFeed
var _cpu_followup := false
var _surrender_button: Button
var _back_button: Button
var _status: CardMatchStatus
var _online_ctl: CardMatchOnline
var _emote: CardMatchEmote
var _alert: CardMatchAlert
var _clock_dial: TurnClockDial
var _damage_assist: CardMatchDamageAssist
var _history: CardMatchActionHistory
var _puzzle: CardMatchPuzzle
var _solo: CardMatchSolo
var _geometry: CardMatchGeometry
var _touch: CardMatchTouch
var _hand_layout: CardMatchHandLayout
var _cpu_ctl: CardMatchCpu
var _pointer: CardMatchPointer
## 向きが変わったときに置き直す下地・卓まわり(`CardMatchArrange`)。
var _backdrop: MatchBackdrop
var _action_panel: ActionColumnPanel
var _table_dust: BoardDust
var _hand_panel: HandLeatherPanel
## 縦画面のメニュー(ログ・エモート・投了)。
var _menu: CardMatchMenu


func _ready() -> void:
	# **`_build()` より先に作る。**組み立ての途中で駒のシグナルへ接続されるため、
	# 後から作ると接続の時点で null を掴む(`_detail` を後から作って踏んだのと同じ穴)。
	_touch = CardMatchTouch.new(self)
	_hand_layout = CardMatchHandLayout.new(self)
	_cpu_ctl = CardMatchCpu.new(self)
	_pointer = CardMatchPointer.new(self)
	_build()
	set_process(true)
	_outcome = CardMatchOutcome.new(self)
	_finale = CardMatchFinale.new(self)
	_geometry = CardMatchGeometry.new(self)
	_strike = CardMatchStrike.new(self)
	_effect_strike = CardMatchEffectStrike.new(self)
	_sound = CardMatchSound.new(self)
	_effects = CardMatchEffects.new(self)
	_online_ctl = CardMatchOnline.new(self)
	_targets = CardMatchTargets.new(self)
	_spell = CardMatchSpell.new(self)
	_spell_drag = CardMatchSpellDrag.new(self)
	_effect_target = CardMatchEffectTarget.new(self)
	_clocks = CardMatchClock.new(self)
	_emote = CardMatchEmote.new(self)
	_menu = CardMatchMenu.new(self)
	CardMatchArrange.apply(self)


## 向きが変わった(Architecture.md 4.7節)。盤面の状態は保ったまま部品を置き直す。
func apply_orientation(portrait: bool) -> void:
	CardMatchFastForward.run(self)
	CardMatchLayout.choose(portrait)
	CardMatchArrange.apply(self)


## 卓へ敷くマットを決める(GameDesign.md 9章)。自分の設定と相手の設定を別々に受ける。
## **公開メソッドにしない**——このクラスは既に gdlint の上限へ張り付いており、
## 切り出した進行役(`CardMatchOnline` 等)は他の私設メンバも直に触っている。
func _set_playmats(own_id: String, foe_id: String) -> void:
	if _table == null:
		return
	_table.own_mat = own_id if PlaymatLibrary.has(own_id) else PlaymatLibrary.DEFAULT_ID
	_table.foe_mat = foe_id if PlaymatLibrary.has(foe_id) else PlaymatLibrary.DEFAULT_ID


func _reset_for_new_match() -> void:
	CardMatchReset.run(self)


## CPU戦を開始する。`difficulty` 省略時は前回選んだ思考レベルを使う(GameDesign.md 13章)。
## `tutorial_script` を渡すと誘導対局として始める(GameDesign.md 18章)。CPUの手を
## 台本から出す `TutorialCpuStrategy` に差し替え、マリガンの札の選択を塞ぐ。
## `foe_name` は対局中に出す相手の名前(既定「CPU」。13章「CPU ・ デッキ名」)。
## `settings` はCPU戦の設定(13章)。省略すると従来のCPU戦(待っている間のCPU戦・誘導対局)。
func start_cpu_match(
	deck_self: Array,
	deck_foe: Array,
	difficulty: int = -1,
	keep_deck_order: bool = false,
	tutorial_script: TutorialScriptData = null,
	foe_name: String = "CPU",
	settings: CpuMatchSettings = null
) -> void:
	_cpu_ctl.start(
		deck_self, deck_foe, difficulty, keep_deck_order, tutorial_script, foe_name, settings
	)


## 待っている間のCPU戦(GameDesign.md 11章)を、勝敗・砂金・戦績・リプレイを残さずに打ち切る。
func abandon_match() -> void:
	_reset_for_new_match()


## 誘導対局を始める(GameDesign.md 18章)。中身は通常のCPU戦で、指示を重ねるだけ。
func start_tutorial_match() -> void:
	CardMatchBuild.start_tutorial(self)


## オンライン対戦の3つの入口は `CardMatchOnline` が持つ(Architecture.md 4.0節)。
func start_online_match(
	deck_self: Array,
	client: FirestoreClient,
	p_match_id: String,
	p_my_side: int,
	is_room: bool = false,
	opponent_uid: String = "",
	time_limit: bool = true,
	is_ranked: bool = false
) -> void:
	await _online_ctl.start(
		deck_self, client, p_match_id, p_my_side, is_room, opponent_uid, time_limit, is_ranked
	)


func resume_online_match(client: FirestoreClient, record: Dictionary) -> bool:
	return await _online_ctl.resume(client, record)


## 持ち時間が尽きた。**減っているのは手番側の時計であり、相手の手番でも発火する**ため、
## 自分の側でなければ何もしない。申告できるのは自分の時間切れだけで(GameDesign.md 11章)、
## 相手の時間切れは `_watch_opponent_timeout()` が猶予を置いて拾う。
## **これは敗北ではなく手番の強制終了**(GameDesign.md 5章)。連続の上限に達したときだけ、
## 適用した `MatchState` の側が終局させる。
func _on_local_timeout(side: int) -> void:
	if side != my_side:
		return
	if state != null and not state.is_match_over():
		# ターン終了を押したときと同じく、選びかけの手を相手の手番へ持ち越さない。
		_selection.clear()
		_hide_detail()
		_perform({"type": "time_up", "side": my_side})


func _process(delta: float) -> void:
	if _emote != null:
		_emote.tick(delta)
	_shake.tick(delta)
	_clocks.tick(delta)
	_spell_drag.tick()
	_touch.tick_attack_drag()


func _on_action_received(action: Dictionary) -> void:
	if action.get("type", "") == "emote":
		if _emote != null:
			_emote.handle_emote(action)
		return
	_strike.capture(action)
	MatchAction.apply(state, action)
	if _clocks.active() and state != null and not state.is_match_over():
		_clocks.start_turn()
		# 添えられた残り時間で上書きするのは、相手の手番がまだ続いている間だけ。
		# 手番が移ったなら、その側の時計は手番ぶんの持ち時間から数え直す。
		if action.has("clock") and state.current_turn != my_side:
			_clocks.overwrite_foe(float(action["clock"]))
	_finish_action()


## リプレイ再生モードとして開始する(GameDesign.md 12章)。
## 手番の判定を使わず、`_interactive` で操作をまとめて塞ぐ。
func start_replay(record: Dictionary) -> bool:
	_reset_for_new_match()
	_cpu = null
	_online = null
	_interactive = false
	# 自分の対局・共有した人の対局は、その人を手前に置く(GameDesign.md 32章)。
	my_side = MatchState.Side.B if str(record.get("view", "a")) == "b" else MatchState.Side.A
	_log.set_perspective(my_side)
	var players: Dictionary = record.get("players", {})
	for key: String in ["a", "b"]:
		var bar := bar_for(MatchState.Side.A if key == "a" else MatchState.Side.B)
		var player: Dictionary = players.get(key, {})
		bar.display_name = str(player.get("name", ""))
		bar.icon_id = str(player.get("icon", UserProfileLibrary.DEFAULT_ICON_ID))
		bar.title_id = str(player.get("title", UserProfileLibrary.DEFAULT_TITLE_ID))
	if _replay == null:
		_replay = CardMatchReplay.new()
		_replay.state_rebuilt.connect(_on_replay_state)
		add_child(_replay)
		_replay.apply_layout(layout)
	return _replay.load_record(record)


## 指定の手数まで進めた局面へ飛ぶ(再生コントロールと検証から使う)。
func replay_goto(count: int) -> void:
	if _replay != null:
		_replay.goto(count)


## 巻き戻すたびに `MatchState` が作り直されるため、購読も張り直す。
func _on_replay_state(new_state: MatchState) -> void:
	if state != null and is_instance_valid(state):
		state.queue_free()
	state = new_state
	refresh()


## 相手の手番中・準備中は操作できない。
func stop_networking() -> void:
	if _online != null:
		_online.stop()
	if _setup != null:
		# 対局が始まる前の中断は「取りやめ」なので、復帰の記録も残さない。
		OnlineResume.clear()
		await _setup.cancel()


# --- 組み立て -----------------------------------------------------------


## 対局を開始する共通処理。CPU戦とオンラインで同じ経路を通す。
func _begin_state(
	deck_a: Array,
	deck_b: Array,
	seed_value: int,
	use_mulligan: bool = false,
	first_side: int = MatchState.Side.A,
	use_coin: bool = MatchState.COIN_ENABLED
) -> void:
	state = MatchState.new()
	add_child(state)
	_started_msec = Time.get_ticks_msec()
	CardMatchBuild.apply_keep_deck_order(self, state)
	state.turn_started.connect(_on_turn_started)
	state.match_ended.connect(_on_match_ended)
	# 砂の演出。**ダメージ(消える)とターン終了の1粒(落ちる)を別経路で受ける**
	# (GameDesign.md 9章)。取り違えるとルールを誤解するため。
	state.unit_damaged.connect(_strike.on_unit_damaged)
	state.unit_ticked.connect(_strike.on_unit_ticked)
	state.unit_flipped.connect(
		func(side: int, slot: int) -> void: _flip_beam.play_flip(self, side, slot)
	)
	# 反転権(GameDesign.md 2章)は敵味方どちらの駒も対象に取れるため、
	# 誰が手を出したのかを別に運ぶ専用の信号で受ける(`unit_flipped` とは別経路)。
	state.flip_right_used.connect(
		func(actor_side: int, target_side: int, slot: int) -> void:
			_flip_beam.play_flip(self, target_side, slot, actor_side)
	)
	_log.set_perspective(my_side)
	state.start_match(deck_a, deck_b, first_side, seed_value, use_coin, use_mulligan)
	# 駒を初めて出す瞬間に絵を読んで止まらないよう、マリガンの間に両者のデッキの絵を読んでおく。
	var own_first := [deck_a, deck_b] if my_side == MatchState.Side.A else [deck_b, deck_a]
	var art_keys := []
	for deck: Array in own_first:
		for entry in deck:
			if entry is CardData and not entry.is_spell:
				art_keys.append(entry.art_key())
	HourglassPreload.request(art_keys)
	_log.watch(state)
	# デイリーミッションの進捗(GameDesign.md 23章)。数えるだけで、
	# 書き込むのは終局のとき(`CardMatchOutcome`)。再生では数えない。
	if _interactive:
		DailyMissionService.watch(state, my_side)
	_feed.watch(self, _log)
	# 効果音と演出は配り終えてから張る(初期手札のドローまで鳴らさないため)。
	if not silent:
		_sound.watch(state)
	_effects.watch(state)
	_history.watch(state)
	# 設置効果・砂術・余砂の「紋章が飛ぶ一撃」(GameDesign.md 9章)。
	_effect_strike.watch(state)
	# 決着で止めた対局のBGMを、「もう一度」で戻す(GameDesign.md 9章)。
	if not silent:
		MusicPlayer.play(MusicPlayer.Track.MATCH)
	refresh()


func _build() -> void:
	# 下地と卓は最初に足して盤面の駒より背面へ置く。
	_backdrop = MatchBackdrop.new()
	add_child(_backdrop)
	# 行動の列の地。ボタンより先に足して背面へ置く(GameDesign.md 9章「対局画面の再構築」)。
	_action_panel = ActionColumnPanel.new()
	add_child(_action_panel)
	_table = BoardTable.new()
	add_child(_table)
	# 卓の上に薄く漂う砂埃(GameDesign.md 9章「空気感」)。カードより先に足し、
	# 駒の絵の手前へは出ないようにする。
	_table_dust = BoardDust.new()
	add_child(_table_dust)
	# 時計は卓より手前(縦では卓のレールの右端の上に掛かる)。
	_clock_dial = CardMatchBuild.make_clock_dial(self)
	_foe_bar = CardMatchBuild.make_bar(self, true)
	_own_bar = CardMatchBuild.make_bar(self, false)
	_foe_slots = CardMatchBuild.make_row(self, true)
	_own_slots = CardMatchBuild.make_row(self, false)
	# 手札は「手元の面」の上に置く(GameDesign.md 9章)。革の面を、乗る手札のCardViewより
	# 先に足して背面へ回す(札が宙に浮いて見えないようにするための下敷き)。
	_hand_panel = HandLeatherPanel.new()
	add_child(_hand_panel)
	# 手札の最大枚数に、シビルが並べる山札の一番上の1枚を足す。
	for i in MatchState.DECK_SIZE + 1:
		var view := CardView.new()
		view.mode = CardView.Mode.HAND
		view.visible = false
		view.hover_zoom = true
		view.pressed.connect(_touch.on_hand_pressed)
		view.drag_started.connect(_touch.on_hand_drag_started)
		view.drag_ended.connect(_touch.on_hand_drag_ended)
		view.hovered.connect(_pointer.on_view_hovered)
		view.mouse_exited.connect(_pointer.on_view_left)
		add_child(view)
		_hand_views.append(view)
	var pressable: Array[CardView] = []
	for views in [_hand_views, _foe_slots, _own_slots]:
		pressable.append_array(views)
	_pointer.watch_views(pressable)
	# 反転だけは選んだ駒のすぐ下へ出す。位置は `_refresh_buttons()` が毎回決める。
	_flip_button = CardMatchBuild.add_button(self, "反転", CardMatchLayout.FLIP_BUTTON_SIZE)
	_flip_button.visible = false
	_flip_fold = ButtonFold.new(_flip_button)
	_flip_button.pressed.connect(_on_flip_pressed)
	# `_targets` は `_build()` の後に作るため、乗った時点で引く。
	_flip_button.mouse_entered.connect(func() -> void: _targets.show_flip_forecast())
	_flip_button.mouse_exited.connect(func() -> void: _targets.clear_forecast())
	CardMatchBuild.action_column(self)
	# 反転権も行動の列の一員。重ね物(マリガンの暗幕など)より先に足して背面へ置く。
	_flip_right = CardMatchFlipRight.new(self)
	_cpu_timer = Timer.new()
	_cpu_timer.one_shot = true
	_cpu_timer.timeout.connect(_cpu_ctl.take_action)
	add_child(_cpu_timer)
	# 盤面へ重ねるもの(光の筋・実況・マリガン・ログ・結果パネル等)は最後に足す。
	CardMatchBuild.overlays(self)


# --- 表示の同期 ---------------------------------------------------------


func refresh() -> void:
	if state == null:
		return
	var foe := MatchState.other_side(my_side)
	refresh_bars()
	var live: bool = _interactive and not state.is_match_over()
	_own_bar.active = live and state.current_turn == my_side
	_foe_bar.active = live and state.current_turn == foe
	_refresh_row(_foe_slots, foe)
	_refresh_row(_own_slots, my_side)
	_refresh_hand()
	_targets.refresh()
	_refresh_buttons()
	if _damage_assist != null:
		_damage_assist.sync()
	_status.set_targeting(_target_prompt_shown(), _target_stage())
	_status.set_jailed(
		live and state.current_turn == my_side and CardSealEffects.flip_locked(state, my_side)
	)
	# 対象選択に入った・演出が始まったぶんは、ホバーが動かなくてもここで引っ込める。
	if _detail != null:
		_detail.sync()


func _refresh_row(views: Array[CardView], side: int) -> void:
	for i in MatchState.BOARD_SIZE:
		var unit: CardInstance = state.board[side][i]
		views[i].show_unit(unit)
		views[i].exhausted = unit != null and side == my_side and not unit.can_attack()
		views[i].ready_mark = unit != null and side == my_side and unit.can_attack()
		views[i].seized_band = _seized_band(unit, side)
		views[i].lock_mark = CardSealEffects.mark_of(unit)
		views[i].selected = false
		views[i].enabled = true
		views[i].preview_health = -1
		views[i].preview_dead = false
		views[i].flip_preview = {}
		views[i].crack_preview = false
		# 攻撃できる自分の駒はドラッグでも運べる(GameDesign.md 9章)。
		views[i].draggable = side == my_side and _my_turn() and unit != null and unit.can_attack()
		views[i].operable = side == my_side and _my_turn() and unit != null


## 奪った駒の台座の縁の帯の色。元の持ち主の側が自分なら自分の色、相手なら相手の色。奪われていなければ透明。
func _seized_band(unit: CardInstance, board_side: int) -> Color:
	if unit == null or not CardTurncoatEffects.is_seized(unit, board_side):
		return Color.TRANSPARENT
	return UiPalette.GOOD if unit.owner_side == my_side else UiPalette.FOE


func _refresh_hand() -> void:
	var hand: Array = MatchDeckTop.playable_hand(state, my_side)
	# 位置・沈み・暗さは `CardMatchHandLayout` が持つ(GameDesign.md 9章「対局画面の手触り」)。
	# 手札は最大10枚を超えうるため、収まらなくなったら重ねてでも領域内に留める
	# (はみ出すと「ログ」「投了」のボタンへ潜り込んでしまう)。
	_hand_layout.apply(hand, state.current_turn == my_side)
	var count: int = mini(hand.size(), _hand_views.size())
	for i in _hand_views.size():
		var view := _hand_views[i]
		if i >= count:
			continue
		var usable: bool = state.can_play(my_side, i) or state.can_cast(my_side, i)
		view.play_cost = state.play_cost(my_side, hand[i])
		view.show_card(hand[i], _my_turn() and usable)
		view.selected = _selection.is_hand(i)
		view.deck_top = i >= state.hand[my_side].size()
		view.draggable = view.enabled


## 2段の対象選択の札を選んでいるなら、いま何段目か(1か2)。そうでなければ 0。
func _target_stage() -> int:
	if _selection == null or not _selection.is_targeting() or state == null:
		return 0
	var card: CardData = MatchDeckTop.card_at(state, my_side, _selection.hand_index)
	if (
		card == null
		or not CardMatchEffectTarget.needs_ally_pick(
			CardCastRules.acting_card(state, my_side, card)
		)
	):
		return 0
	return 2 if _selection.is_ally_stage() else 1


## 「対象を選ぶ」の案内を出す間か。砂術を掴んでいる間は「押す」操作が無いため出さない(GameDesign.md 9章「砂術」)。
func _target_prompt_shown() -> bool:
	return (
		_selection != null
		and (_selection.is_targeting() or _selection.is_flip_right())
		and not _spell_drag.active()
	)


func _refresh_buttons() -> void:
	var over: bool = state.is_match_over()
	_end_turn_button.visible = _interactive
	_end_turn_button.disabled = not _my_turn()
	_end_turn_button.modulate = Color(1, 1, 1)
	_log_button.visible = _interactive
	# 誘導対局はスキップと役目が重なるため投了を出さない(GameDesign.md 18章)。
	var is_tutorial := _tutorial != null and _tutorial.visible
	_surrender_button.visible = _interactive and not over and not is_tutorial
	# 攻略サイトから開いた再生には戻る先が無い(GameDesign.md 32章)。
	_back_button.visible = not _interactive and not ReplayLaunch.requested()
	# 横は「対象を選ぶ」の札がコインの席の下へ入るため、札が出ている間はコインを退ける(GameDesign.md 9章)。
	var coin_in_the_way: bool = not layout.portrait and _target_prompt_shown()
	_coin_button.visible = (
		_interactive and state.coin_available.get(my_side, false) and not coin_in_the_way
	)
	_coin_button.disabled = not _my_turn()
	var show_flip := (
		_selection.is_board_selection() and _my_turn() and state.can_flip(my_side, _selection.slot)
	)
	_flip_fold.set_shown(show_flip)
	# ボタンはキーワードの行の席へ出るため、出ているあいだその駒のキーワードは隠す。
	for i in _own_slots.size():
		_own_slots[i].keywords_hidden = show_flip and i == _selection.slot
	if show_flip:
		_flip_button.position = _flip_button_position(_selection.slot)
		# タッチにはホバーが無いため、反転の予測はボタンを出した時点で出す(GameDesign.md 9章)。
		if TouchInput.active:
			_targets.show_flip_forecast()
	if _emote != null:
		_emote.refresh()
	if _flip_right != null:
		_flip_right.refresh()
	if _menu != null:
		_menu.refresh()


## 選んだ駒の名前の行の下(キーワードの行の席)。駒の中心へ横を揃え、名前の行の下端へわずかに重ねて置く。
func _flip_button_position(slot: int) -> Vector2:
	var view: CardView = _own_slots[slot]
	var x: float = view.position.x + (view.size.x - layout.flip_button_size.x) * 0.5
	var center_y: float = view.position.y + view.size.y * 0.5
	var name_bottom := center_y + (view.name_row_bottom() - view.size.y * 0.5) * view.base_scale
	return Vector2(x, name_bottom - CardMatchLayout.FLIP_BUTTON_NAME_TUCK)


func _my_turn() -> bool:
	if not _interactive or _strike.busy():
		return false
	return state != null and not state.is_match_over() and state.current_turn == my_side


## 対局が終わったらポーリングを止める(Architecture.md 6.1節)。ホームへ戻った後も
## Firestoreを読み続けないようにするため。
func _stop_polling() -> void:
	if _online != null:
		_online.stop()


# --- 詳細(ホバー中だけ表示) --------------------------------------------


## 出し消しは `CardMatchDetail` が持つ(GameDesign.md 9章)。ここに残すのは、
## 手を指した直後など「盤面が変わったから消す」側の呼び出しだけ。
func _hide_detail() -> void:
	if _detail != null:
		_detail.hide_now()


# --- 操作 ---------------------------------------------------------------


func _on_flip_pressed() -> void:
	if not _my_turn() or not _selection.is_board_selection():
		return
	if not _tutorial.gate_flip_confirm():
		return
	_perform(MatchAction.flip(my_side, _selection.slot))
	refresh()


func _on_coin_pressed() -> void:
	if _my_turn():
		_perform({"type": "coin", "side": my_side})
		refresh()


func _on_end_turn_pressed() -> void:
	if _my_turn() and _tutorial.gate_end_turn():
		_selection.clear()
		_hide_detail()
		_perform(MatchAction.end_turn(my_side))


func hand_view(index: int) -> CardView:
	return _hand_views[index]


func own_slot_view(slot: int) -> CardView:
	return _own_slots[slot]


func foe_slot_view(slot: int) -> CardView:
	return _foe_slots[slot]


func selection_kind() -> int:
	return _selection.kind


func battle_log() -> CardMatchLog:
	return _log


func _on_surrender_pressed() -> void:
	if state != null and not state.is_match_over():
		_perform({"type": "surrender", "side": my_side})


# --- 手番・CPU ----------------------------------------------------------


## 墓地の中身を見る。山札の中身は見られない(GameDesign.md 9章)。
func _on_graveyard_pressed(opponent: bool) -> void:
	if state == null:
		return
	var side: int = MatchState.other_side(my_side) if opponent else my_side
	_pile.open_pile("相手の墓地" if opponent else "あなたの墓地", state.graveyard[side])


func _on_mulligan_confirmed(indices: Array) -> void:
	if state == null or not state.mulligan_pending:
		return
	_perform(MatchAction.mulligan(my_side, indices))


## 自分の1手を適用する。オンラインなら同時に相手へ送る。
## **すべての操作をこの1箇所へ通す**ことで、送信し忘れる経路が生まれないようにする。
func _perform(action: Dictionary) -> void:
	if _emote != null and action.get("type", "") != "emote":
		_emote.close_popup()
	_strike.capture(action)
	# 送信は適用より先に積む。決着の手は適用の中で記録の送信待ち(`CardMatchOutcome`)を起こすため、
	# 後から積むと待ちが空振りし、棋譜の末尾(投了・時間切れ・とどめ)が欠ける。
	if _online != null:
		var payload := action.duplicate(true)
		# 持ち時間は各手に添えて送る(GameDesign.md 11章)。通信の遅延ぶん相手の時計を
		# 手元で減らし続けると、実際より早く時間切れと判定してしまうため。
		if _clocks.active():
			payload["clock"] = _clocks.remaining(my_side)
		_online.send(payload)
	MatchAction.apply(state, action)
	if _puzzle != null and _puzzle.active():
		_puzzle.after_action(action)
	_clocks.start_turn()
	_finish_action()


## 1手を適用し終えたときの締め。攻撃なら演出を挟み、終わってから表示を更新する。
## **すべての適用経路(自分・オンライン・CPU)をここへ通す**ことで、
## 演出を挟むかどうかの判断が1箇所に収まる。
##
## 設置効果が単体を狙う「紋章の一撃」(`CardMatchEffectStrike`)は、`MatchAction.apply()`
## の中で既に組み上がっている(`effect_struck` を受けて armed 済み)ため、ここでは
## `busy()` を見るだけでよい。攻撃(`_strike`)と違って `play()` に当たる関数を持たない。
func _finish_action() -> void:
	if _strike.play():
		return
	if _effect_strike.busy():
		return
	on_strike_finished()


## 攻撃の演出が終わった(攻撃でなければ即座に呼ばれる)。
func on_strike_finished() -> void:
	refresh()
	_finale.on_actions_settled()
	_cpu_ctl.on_actions_settled()


## 情報帯。ドロー・疲労の演出の出どころとして進行役から引く。
func bar_for(side: int) -> PlayerInfoBar:
	return _own_bar if side == my_side else _foe_bar


## 攻撃・設置効果の紋章突撃の演出中かどうか。効果音・演出を当たる瞬間まで
## 持ち越すかの判断に使う。
func strike_busy() -> bool:
	return _strike.busy() or _effect_strike.busy()


## 盤面の1枠の表示。切り出した進行役(`CardMatchStrike` 等)からも引く。
func view_at(side: int, slot: int) -> CardView:
	return _own_slots[slot] if side == my_side else _foe_slots[slot]


## 情報帯だけを同期する。攻撃が当たった瞬間にHPを合わせるために使う
## (盤面の駒は演出が終わるまで更新しない)。
func refresh_bars() -> void:
	if state == null:
		return
	var foe := MatchState.other_side(my_side)
	_foe_bar.show_state(state, foe, int(state.hp_max.get(foe, MatchState.INITIAL_HP)))
	_own_bar.show_state(state, my_side, int(state.hp_max.get(my_side, MatchState.INITIAL_HP)))


## いま操作を受け付ける対局か(再生では実況を出さない)。
func is_interactive() -> bool:
	return _interactive


## マリガン画面が開いているか。詳細をホバーで出してよいかの判断に使う。
func mulligan_open() -> bool:
	return _mulligan != null and _mulligan.is_open()


## 反転した。行った側の情報帯から対象の駒へ光の筋を伸ばし、届いた瞬間に駒を裏返す。
## 自分の駒しか反転できないため、筋の向き(上から / 下から)がそのまま
## 「どちらのプレイヤーが手を出したのか」を示す。
func _on_turn_started(side: int) -> void:
	_mulligan.close()
	_hide_detail()
	refresh()
	# **対局そのものが始まった瞬間だけ、専用の幕を出す**(GameDesign.md 9章)。
	# パズル(1手番だけの局面)と誘導対局は、すなえるの案内と重なるため対象にしない。
	var is_puzzle := _puzzle != null and _puzzle.active()
	var is_tutorial := _tutorial != null and _tutorial.visible
	if _match_start_pending and _interactive and not is_puzzle and not is_tutorial:
		_match_start_pending = false
		if not state.is_match_over():
			var foe_name := _foe_bar.display_name
			_feed.announce_match_start(
				side == my_side,
				AccountService.display_name_or_default(),
				foe_name if not foe_name.is_empty() else "対戦相手",
				_foe_note
			)
			_cpu_ctl.on_turn_started(side, true)
			return
	_match_start_pending = false
	# 自分の番が回ってきたことだけ知らせる。相手の番であることは情報帯の縁と実況で分かる。
	# **誘導対局では出さない**(GameDesign.md 9章)。手番の流れはすなえるの帯が案内するため。
	if side == my_side and _interactive and not state.is_match_over() and not is_tutorial:
		_feed.announce_turn()
	_cpu_ctl.on_turn_started(side)


## 対局を始めてからの秒数(マリガンを含む)。
func elapsed_seconds() -> float:
	return (Time.get_ticks_msec() - _started_msec) / 1000.0


## タッチかどうかを入力ごとに控える(Architecture.md 4.7節)。
func _input(event: InputEvent) -> void:
	TouchInput.note(event)
	_pointer.on_input(event)


## 何もない所の押下での取り消しは `CardMatchPointer` が持つ。
func _gui_input(event: InputEvent) -> void:
	_pointer.on_gui_input(event)


## 右クリック/Escでの取り消しは `CardMatchPointer` が持つ。
func _unhandled_input(event: InputEvent) -> void:
	_pointer.on_unhandled_input(event)


func _on_match_ended(_winner: int) -> void:
	OnlineResume.clear()
	_selection.clear()
	_hide_detail()
	_stop_polling()
	# 結果パネル等は決着の手の演出が終わってから出す(GameDesign.md 9章「決着の瞬間」)。
	_finale.on_match_ended()
