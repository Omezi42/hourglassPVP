class_name CardMatchCpu
extends RefCounted
## CPU戦の進行(Architecture.md 4.0節)。始め方・マリガン・思考の間合い・1手の適用を持つ。
## 何を指すかは `CardCpuStrategy` が決め、ここは「いつ・どう指させるか」だけを持つ。
## 切り出した他の進行役と同じく、画面の私設メンバ(`_cpu` / `_cpu_timer` /
## `_cpu_followup`)を直に触る。

const CPU_THINK_SECONDS := 0.5

## 対局画面(`CardMatchScreen`)。型は `Control` に留める(Architecture.md 4.0.6節)。
var _screen: Control


func _init(screen: Control) -> void:
	_screen = screen


## `CardMatchScreen.start_cpu_match()` の中身。
func start(
	deck_self: Array,
	deck_foe: Array,
	difficulty: int,
	keep_deck_order: bool,
	tutorial_script: TutorialScriptData,
	foe_name: String = "CPU",
	settings: CpuMatchSettings = null
) -> void:
	var s := _screen
	s._reset_for_new_match()
	s._own_deck = deck_self
	if tutorial_script != null:
		s._tutorial.load_script(tutorial_script)
		s._mulligan.picking_disabled = true
		s._cpu = TutorialCpuStrategy.new(s._tutorial)
	else:
		s._cpu = CardCpuStrategy.new()
		s._cpu.difficulty = CardCpuStrategy.resolve_difficulty(difficulty)
	s._interactive = true
	s._match_kind = CurrencyRules.MatchKind.CPU
	s.my_side = MatchState.Side.A
	s._own_bar.display_name = AccountService.display_name()
	s._own_bar.icon_id = AccountService.icon_id()
	s._own_bar.title_id = AccountService.title_id()
	s._foe_bar.display_name = foe_name
	s._foe_bar.icon_id = UserProfileLibrary.CPU_ICON_ID
	s._foe_bar.title_id = UserProfileLibrary.CPU_TITLE_ID
	s._set_playmats(AccountService.playmat_id(), PlaymatLibrary.CPU_ID)
	# 山札の種は対局ごとに決める。
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var seed_value := rng.randi_range(1, 1 << 30)
	s._keep_deck_order = keep_deck_order
	if settings == null:
		s._begin_state(deck_self, deck_foe, seed_value, true)
	else:
		s._cpu_settings = settings
		s._begin_state(
			deck_self,
			deck_foe,
			seed_value,
			settings.mulligan,
			settings.first_side(rng),
			settings.coin
		)
		_apply_hp(settings)
	begin_mulligan()


## ソロモードと同じく直に当てる(`hp_changed` は被弾と誤読されるため出さない)。
func _apply_hp(settings: CpuMatchSettings) -> void:
	var s := _screen
	var foe := MatchState.other_side(s.my_side)
	for pair in [[s.my_side, settings.own_hp], [foe, settings.foe_hp]]:
		s.state.hp_max[pair[0]] = pair[1]
		s.state.hp[pair[0]] = pair[1]
	# 帯は `_begin_state()` で一度24を出している。戻してから出し直し、差を被弾の演出にしない。
	s._own_bar.reset()
	s._foe_bar.reset()
	s.refresh()


## CPUのマリガンは先に決めておく。適用の順序は `MatchState` が A → B に固定するため、
## どちらが先に確定しても同じ対局になる。ソロモード(`CardMatchSolo._begin_battle()`)も
## `_begin_state()`のあとにこれを呼ぶ(Architecture.md 10.15節)。
func begin_mulligan() -> void:
	var s := _screen
	if not s.state.mulligan_pending:
		_open_without_mulligan()
		return
	var foe := MatchState.other_side(s.my_side)
	s._perform(MatchAction.mulligan(foe, s._cpu.choose_mulligan(s.state, foe)))
	# 誘導対局は場面を挟まない(GameDesign.md 11章)。
	if s._mulligan.picking_disabled:
		s.show_mulligan()
	else:
		s.open_match()


## マリガンを切った対局。先手のCPUは、場面が盤面になってから考え始める。
func _open_without_mulligan() -> void:
	var s := _screen
	var waiting: bool = not s._cpu_timer.is_stopped()
	s._cpu_timer.stop()
	s.open_match(
		func() -> void:
			if waiting:
				schedule()
	)


## 考える間を置いてから指させる。誘導対局では帯の予告文を読める長さまで延びる。
func schedule(delay_scale := 1.0) -> void:
	if _screen._cpu_settings != null:
		delay_scale *= _screen._cpu_settings.speed_scale()
	_screen._cpu_timer.start(_screen._tutorial.cpu_delay(CPU_THINK_SECONDS * delay_scale))


## 手番が回ってきた。CPUの番なら考え始める。
func on_turn_started(side: int) -> void:
	var s := _screen
	if s._cpu == null or side == s.my_side or s.state.is_match_over():
		return
	schedule()


## 1手の演出が終わった。同じ手番の続きがあれば短い間で次を指す。
func on_actions_settled() -> void:
	var s := _screen
	if not s._cpu_followup:
		return
	s._cpu_followup = false
	if s._cpu != null and not s.state.is_match_over():
		schedule(0.4)


func take_action() -> void:
	var s := _screen
	if s._cpu == null or s.state.is_match_over():
		return
	var side: int = s.state.current_turn
	if side == s.my_side:
		return
	var action: Dictionary = s._cpu.choose_action(s.state, side)
	if action.is_empty():
		return
	s._strike.capture(action)
	MatchAction.apply(s.state, action)
	# 続けて指すのは演出が終わってから。重ねると駒が2体同時に渡ってしまう。
	s._cpu_followup = action["type"] != "end_turn" and not s.state.is_match_over()
	s._finish_action()


## 同じデッキ・同じ設定でもう1局(GameDesign.md 9章・13章)。相手のデッキが「ランダム」なら選び直す。
func rematch() -> void:
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var settings: CpuMatchSettings = _screen._cpu_settings
	var deck: Dictionary = (
		settings.pick_foe_deck(rng) if settings != null else CardCpuDecks.pick(rng)
	)
	var foe_name: String = deck["name"] if settings != null else CardCpuDecks.foe_name(deck)
	_screen.start_cpu_match(_screen._own_deck, deck["cards"], -1, false, null, foe_name, settings)
