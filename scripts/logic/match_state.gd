class_name MatchState
extends Node
## v5.0の対局そのもの(GameDesign.md 2〜5章)。UIに依存しない唯一の真実を保持する。
## 旧ルール(位相制)の GameState とは別物であり、混ぜて使わない。

signal hp_changed(side: int, new_hp: int)
signal mana_changed(side: int, current: int, maximum: int)
signal hand_changed(side: int)
signal board_changed(side: int)
## 砂時計が場に出たとき。
signal unit_played(side: int, slot: int)
## 砂術を撃ったとき(GameDesign.md 6章)。盤面を経由しないため unit_played は出ない。
signal spell_cast(side: int, card: CardData)
## 砂時計が持ち主の手札へ戻ったとき(砂術。破壊ではないため余砂は発火しない)。
signal unit_returned(side: int, slot: int, card: CardData)
## 砂時計がダメージを受けたとき(amount は実際に消えた砂の量)。
signal unit_damaged(side: int, slot: int, amount: int)
## 硝子が最初のダメージを1度だけ無効にした(GameDesign.md 9章)。膜が割れたことを
## その場で示さないと、次の攻撃が通るかどうかを判断できない。
signal unit_shielded(side: int, slot: int)
## 毒砂で体力が0になった。続く `unit_destroyed` を割れではなく溶解で見せるため(GameDesign.md 9章)。
signal unit_poisoned(side: int, slot: int)
## 砂時計が破壊されたとき。
signal unit_destroyed(side: int, slot: int, card: CardData)
signal unit_flipped(side: int, slot: int)
## 反転権を使った(GameDesign.md 2章)。`actor_side` が使った側、`target_side`/`slot` が
## 反転させた駒。敵味方どちらの駒も対象に取れるため、`unit_flipped` とは別の信号にする
## (演出の光の筋が「誰が手を出したか」を示すには actor_side が要る)。
signal flip_right_used(actor_side: int, target_side: int, slot: int)
## 反転トリガーの2回目を起こす直前(マエストロ。GameDesign.md 6章)。`maestro_slot` が起こした駒、
## `unit_slot` が返った駒(どちらも `side` の側)。演出の合図を2回目の効果より前へ挟むために出す。
signal flip_trigger_echoed(side: int, maestro_slot: int, unit_slot: int)
## ターン終了時に砂が1粒落ちたとき。**ダメージ(砂が消える)とは別のシグナルにする**。
## UI側でこの2つを別の演出として描き分けるため(GameDesign.md 9章)。
signal unit_ticked(side: int, slot: int)
## 効果で砂が上へ戻ったとき(攻撃力-amount / 体力+amount。GameDesign.md 6章)。
## **落砂(`unit_ticked`)・被ダメージとは別のシグナルにする**。落砂の逆向きの流れとして
## 描き分けるため(取り違えるとルールを誤解する。GameDesign.md 9章)。
signal unit_raised(side: int, slot: int, amount: int)
## 攻撃が行われたとき。target_slot が -1 なら相手プレイヤーへの攻撃。
signal attack_performed(side: int, slot: int, target_slot: int)
signal mulligan_finished
signal turn_started(side: int)
## 山札から手札へ引いた枚数。ドローの動きを見せるために持つ。
signal cards_drawn(side: int, count: int)
## 山札の一番上を相手にも見せた(ルーン・未来視。GameDesign.md 6章「山札の上を扱う効果」)。
signal deck_revealed(side: int, card: CardData)
## 山札の上から count 枚を墓地へ置いた(シャフト・ディガー・ホロスコープ・スコープ・予兆)。
signal deck_milled(side: int, count: int)
## 山札が尽きた側が受ける疲労ダメージ。**発生源が駒ではなく山札にある**ため、
## 通常の被ダメージとは別の経路で知らせる(GameDesign.md 9章)。
signal fatigue_damage(side: int, amount: int)
## 設置効果・砂術・余砂が対象へ「紋章の一撃」を届ける(GameDesign.md 9章)。
## 適用の直前に発行する。`source_slot` は出どころの型(`origin`)によって意味が変わる
## (Architecture.md 4.0節「紋章の出どころ」)。**光の筋(旧 `effect_targeted`)は
## 廃止済み**——単体を狙う効果はすべてここへ、全体を狙う効果は下の複数版へ移った。
signal effect_struck(
	source_side: int, source_slot: int, target_side: int, target_slot: int, style: int, origin: int
)
## `effect_struck` の複数対象版(GameDesign.md 9章)。相手全体・味方全体を狙う効果
## (スイープ・バースト・レガシー等)が対象の数だけ紋章を同時に飛ばすために使う。
## `targets` は `{"side":..., "slot":...}` の配列。
signal effect_struck_many(
	source_side: int, source_slot: int, targets: Array, style: int, origin: int
)
## ドローを起こす設置効果・トリガーが、盤面上の駒から発動した(GameDesign.md 9章)。
## 山札の脈打ち(`cards_drawn`)とは別に、**発火元の駒自身へ紋章の光を添える**ための信号。
## UNIT起源(盤面に残っている駒から発動)のときだけ発行する。SPELL/DEATH起源のドローは
## `effect_struck` を PULSE で発行する(呼び出し側の判断。Architecture.md 4.0節)。
signal effect_drawn(source_side: int, source_slot: int, count: int)
signal match_ended(winner: int)
## 持ち時間が尽きて手番を強制的に終えた(GameDesign.md 5章)。`count` は連続回数。
signal turn_forfeited(side: int, count: int)
## トリガー(設置・反転・余砂・落砂・被弾)が実際に発火した。**効果を持つ駒だけ**が出す。
## デイリーミッションの進捗(GameDesign.md 23章)のように「何回働いたか」を数える側の受け口。
signal trigger_fired(side: int, trigger: int)

enum Side { A, B }
## 決着の要因(GameDesign.md 5章)。
enum EndReason { HP_DEPLETED, SURRENDER, TIMEOUT, DRAW, SPECIAL_WIN }

const INITIAL_HP := 24
const BOARD_SIZE := 6
const DECK_SIZE := 30
const MAX_MANA := 7
const FIRST_PLAYER_HAND := 3
const SECOND_PLAYER_HAND := 4
const FATIGUE_DAMAGE := 1
## 盤面に応じて下がるコストの下限(GameDesign.md 6章の最小コスト)。
const MIN_COST := 1
## コイン(後手が1度だけ使える+1マナ)。GameDesign.md 2章の手番補正。
const COIN_MANA := 1
## コインを配るかどうか(GameDesign.md 2章)。
const COIN_ENABLED := true
## 反転権(GameDesign.md 2章):場の砂時計を敵味方問わず反転できる特殊な行動回数。
## 通常の反転(1体1ターン1回・出したターンは不可)を無視し、マナも不要。
## 後手を多くすることで手番差を補正する。**値は要検証の仮置きで、
## 7章の5指標を見て確定させる**(docs/BalanceReport_v5.md に測定結果を追記する)。
const FLIP_RIGHT_FIRST := 2
const FLIP_RIGHT_SECOND := 3
## 引き分けを避けるための保険。両者が延々とパスし続けた場合に打ち切る。
const MAX_TURNS := 200
## 連続してこの回数だけ手番を時間切れで渡したら敗北(GameDesign.md 5章)。
## 何もしない相手を待ち続ける状態を終わらせるための線で、1手でも指せば数え直す。
const TURN_FORFEIT_LIMIT := 3

var hp: Dictionary = {}
## 最大HP(回復の上限・HPの反転の基準)。既定は INITIAL_HP で、CPU戦の設定とソロモードだけが変える。
## 教材の盤面のように `start_match()` を通らない局面もあるため、読む側は `get(side, INITIAL_HP)` で読む。
var hp_max: Dictionary = {}
var mana: Dictionary = {}
var max_mana: Dictionary = {}
## 次の手番のマナが少なく始まる量(Side をキーにした int。早鐘の刻)。その側の手番の始め、回復の後に引いて0へ戻す。
## 重なれば足す。画面は「次 −n」と出す。
var mana_debt: Dictionary = {}
## 次の手番へ持ち越すマナ(Side をキーにした int。スルース)。手番の終わりに残したマナを書き、次の手番の回復に足して0へ戻す。
var mana_carry: Dictionary = {}
## 次の相手の手番に反転も反転権も使えない側(Side をキーにした bool。ジェイラー)。その側の手番の終わりに解ける。
var flip_lock: Dictionary = {}
## 相手の手札を見られる手番の番号(Side をキーにした int。ゴシップ)。`turn_count` と一致するあいだだけ見える。見ていなければ -1。
var foe_hand_seen_on: Dictionary = {}
## 山札(先頭が次に引くカード)。
var deck: Dictionary = {}
var hand: Dictionary = {}
## 場の6枠。空き枠は null。
var board: Dictionary = {}
var graveyard: Dictionary = {}
var current_turn: int = Side.A
## 先手側。手番の補正は「後手が1枚多い」と「後手はコインを持つ」の2つだけで、
## 先手のドローを止める補正は持たない(GameDesign.md 2章)。
var first_side: int = Side.A
var turn_count: int = 0
var end_reason: int = EndReason.HP_DEPLETED
var winner: int = -1
## まだコインを持っているか(Side をキーにした bool)。対局開始時に後手だけ true になる。
var coin_available: Dictionary = {}
## 反転権の残り回数(Side をキーにした int)。対局開始時に先手・後手それぞれの
## 総量が入り、使うたびに減る。ターンをまたいで持ち越せる。
var flip_right_remaining: Dictionary = {}
## このターン、その側の砂時計が反転した回数(Side をキーにした int)。起こし方を問わず数え、
## 手番の始めに両側とも0へ戻す(クレッシェンドが読む。GameDesign.md 6章)。
var flips_this_turn: Dictionary = {}
## 側ごとの、連続した時間切れの回数。持ち時間を短くする段(GameDesign.md 5章)と
## 敗北の判定の両方がこれを見る。**手として送り合うため両者で同じ値になる。**
var turn_forfeits: Dictionary = {}

## ソロモード(GameDesign.md 27章)の特殊ルール用の上書き。**既定値のままなら
## PvP・通常のCPU戦・リーサルパズル・誘導対局を一切変えない**。`CardMatchSolo`が
## `start_match()`の直後、`_begin_turn()`が最初に走る前に設定する(Architecture.md 10.15節)。
## 毎ターン終了時に落ちる砂の粒数。
var sand_drop_count := 1
## true の間、通常の反転(3章)を使えない。反転権(2章)は対象外。
var flip_disabled := false
## 相打ち(4章)で受けるダメージの倍率。双方に同じ倍率がかかるため対称性は崩れない。
var clash_damage_multiplier := 1

## マリガン(初手の引き直し)を待っている間だけ true。
var mulligan_pending := false
## true の間、山札を切らずに渡された順で引く(誘導対局の台本、GameDesign.md 18章)。
## 既定は偽で、オンライン・リプレイ・既存モードの挙動は変えない。
var keep_deck_order := false
## 決着が疲労(デッキ切れ)によるものだったか。バランス検証の必須指標
## 「本体ダメージで決着した割合」(GameDesign.md 7章)を測るために持つ。
var finished_by_fatigue := false
## 予測の写し(`SpellForecast`)だけが立てる。立っている間、だれに当たるか決まっていないランダムな効果は起こさない。
var random_withheld := false

var _effects: CardEffectResolver
var _rng := RandomNumberGenerator.new()
var _match_over := false
var _deck_exhausted: Dictionary = {}
var _mulligan_choice: Dictionary = {}


func _init() -> void:
	_effects = CardEffectResolver.new(self)


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE and _effects != null:
		_effects.release()


## 対局を開始する。deck_a/deck_b は CardData を DECK_SIZE 枚並べた配列。
func start_match(
	deck_a: Array,
	deck_b: Array,
	p_first_side: int = Side.A,
	seed_value: int = 0,
	use_coin_rule: bool = COIN_ENABLED,
	use_mulligan: bool = false
) -> void:
	if seed_value == 0:
		_rng.randomize()
	else:
		_rng.seed = seed_value
	_match_over = false
	winner = -1
	end_reason = EndReason.HP_DEPLETED
	turn_count = 0
	finished_by_fatigue = false
	first_side = p_first_side
	current_turn = p_first_side
	for side in [Side.A, Side.B]:
		hp[side] = INITIAL_HP
		hp_max[side] = INITIAL_HP
		mana[side] = 0
		max_mana[side] = 0
		mana_debt[side] = 0
		mana_carry[side] = 0
		flip_lock[side] = false
		foe_hand_seen_on[side] = -1
		hand[side] = []
		graveyard[side] = []
		_deck_exhausted[side] = false
		coin_available[side] = false
		turn_forfeits[side] = 0
		var slots: Array = []
		slots.resize(BOARD_SIZE)
		board[side] = slots
	deck[Side.A] = deck_a.duplicate() if keep_deck_order else _shuffled(deck_a)
	deck[Side.B] = deck_b.duplicate() if keep_deck_order else _shuffled(deck_b)
	var second_side := other_side(p_first_side)
	coin_available[second_side] = use_coin_rule
	flip_right_remaining[p_first_side] = FLIP_RIGHT_FIRST
	flip_right_remaining[second_side] = FLIP_RIGHT_SECOND
	for i in FIRST_PLAYER_HAND:
		_draw_one(p_first_side)
	for i in SECOND_PLAYER_HAND:
		_draw_one(second_side)
	mulligan_pending = use_mulligan
	_mulligan_choice = {}
	if mulligan_pending:
		return
	_begin_turn()


## 初手の引き直しの選択を受け取る(GameDesign.md 2章)。indices は手札の位置。
## **両者ぶんが揃うまで適用しない**。適用は山札を切り直して乱数を消費するため、
## 届いた順ではなく A → B の固定順で行わないと、同じ種から始めた対局が食い違う。
func mulligan(side: int, indices: Array) -> bool:
	if not mulligan_pending or _mulligan_choice.has(side):
		return false
	_mulligan_choice[side] = indices.duplicate()
	if _mulligan_choice.size() < 2:
		return true
	_apply_mulligan(Side.A)
	_apply_mulligan(Side.B)
	mulligan_pending = false
	mulligan_finished.emit()
	_begin_turn()
	return true


## 手札から外す → 同じ枚数を引く → 外したカードを山札へ混ぜて切り直す、の順。
## 先に山札へ戻すと、引き直したカードがその場で返ってくる。
func _apply_mulligan(side: int) -> void:
	var indices: Array = _mulligan_choice.get(side, [])
	if indices.is_empty():
		return
	var cards: Array = hand[side]
	var picked: Array = []
	var sorted_indices := indices.duplicate()
	sorted_indices.sort()
	sorted_indices.reverse()
	for index in sorted_indices:
		if index < 0 or index >= cards.size():
			continue
		picked.append(cards[index])
		cards.remove_at(index)
	for i in picked.size():
		_draw_one(side)
	# 台本(GameDesign.md 18章)は引き直したカードも切らず、山札の末尾へ戻すだけにする。
	deck[side] = (deck[side] + picked) if keep_deck_order else _shuffled(deck[side] + picked)
	_deck_exhausted[side] = deck[side].is_empty()
	hand_changed.emit(side)


static func other_side(side: int) -> int:
	return Side.B if side == Side.A else Side.A


func is_match_over() -> bool:
	return _match_over


func units(side: int) -> Array:
	var found: Array = []
	for unit in board[side]:
		if unit != null:
			found.append(unit)
	return found


func empty_slots(side: int) -> Array:
	var found: Array = []
	var slots: Array = board[side]
	for i in slots.size():
		if slots[i] == null:
			found.append(i)
	return found


# --- 手番 ---------------------------------------------------------------


func _begin_turn() -> void:
	turn_count += 1
	var side := current_turn
	flips_this_turn.clear()
	max_mana[side] = mini(max_mana[side] + 1, MAX_MANA)
	# 持ち越しは回復に足してから、「次 −n」を引く(GameDesign.md 6章)。
	var refilled := mini(max_mana[side] + int(mana_carry.get(side, 0)), MAX_MANA)
	mana[side] = maxi(refilled - int(mana_debt.get(side, 0)), 0)
	mana_debt[side] = 0
	mana_carry[side] = 0
	mana_changed.emit(side, mana[side], max_mana[side])
	for unit in units(side):
		unit.begin_turn()
	draw(side, 1, false)
	board_changed.emit(side)
	turn_started.emit(side)


## 自分の手番を終える。自分の砂時計の砂が1粒ずつ落ち、手番が相手へ移る。
## `picks` は落砂で選んだ対象(`TurnEndPicks`)。空なら解決の既定に任せる。
func end_turn(picks: Array = []) -> void:
	if _match_over:
		return
	var side := current_turn
	# 自分でターンを終えたなら席にいる。連続の時間切れは数え直す(GameDesign.md 5章)。
	# **`time_up()` はこの後でカウントを書き戻す**ため、ここで消えても矛盾しない。
	turn_forfeits[side] = 0
	_resolve_turn_end_effects(side, picks)
	CardSealEffects.release_turn_locks(self, side)
	if _match_over:
		return
	_store_mana_carry(side)
	_refresh_held_keywords()
	for slot in BOARD_SIZE:
		var unit: CardInstance = board[side][slot]
		if unit == null:
			continue
		# 静止の駒は落ちない。落ちていないのに砂が流れる演出を出さない。
		if unit.tick(sand_drop_count) > 0:
			unit_ticked.emit(side, slot)
		if unit.is_dead():
			_destroy_unit(side, slot)
	CardTurncoatEffects.return_loaned(self, side)
	board_changed.emit(side)
	if _deck_exhausted[side]:
		fatigue_damage.emit(side, FATIGUE_DAMAGE)
		damage_player(side, FATIGUE_DAMAGE)
		finished_by_fatigue = _match_over
	if _match_over:
		return
	if turn_count >= MAX_TURNS:
		_finish(-1, EndReason.DRAW)
		return
	current_turn = other_side(side)
	_begin_turn()


## 手番の終わりに残したマナを、持ち越す駒がいれば次の手番へ預ける。持ち越すのは1回ぶん(2体いても足さない)。
func _store_mana_carry(side: int) -> void:
	if CardEarlyBellEffects.carries_mana(self, side):
		mana_carry[side] = maxi(int(mana[side]), 0)


## 持ち時間が尽きた。**敗北ではなく、その手番を強制的に終えて相手へ渡す**
## (GameDesign.md 5章)。ただし連続 `TURN_FORFEIT_LIMIT` 回で敗北とする。
## 何か1手でも指していれば `end_turn()` がカウントを0へ戻しているため、
## ここへ来るのは「その手番に何もできなかった」場合に限られる。
func time_up(side: int) -> bool:
	if _match_over or current_turn != side:
		return false
	var count: int = int(turn_forfeits.get(side, 0)) + 1
	turn_forfeited.emit(side, count)
	if count >= TURN_FORFEIT_LIMIT:
		_finish(other_side(side), EndReason.TIMEOUT)
		return true
	end_turn()
	# `end_turn()` が0へ戻した後に書き戻す。順序を逆にすると連続を数えられない。
	turn_forfeits[side] = count
	return true


## 投了・切断による時間切れ。どちらも盤面を変えずに相手の勝ちで終局する。
func surrender(side: int, reason: int = EndReason.SURRENDER) -> void:
	if _match_over:
		return
	_finish(other_side(side), reason)


## コインを使う。使えたときだけ true を返す(1対局に1度・自分の手番のみ)。
func use_coin(side: int) -> bool:
	if _match_over or current_turn != side or not coin_available.get(side, false):
		return false
	coin_available[side] = false
	mana[side] += COIN_MANA
	mana_changed.emit(side, mana[side], max_mana[side])
	return true


# --- ドロー -------------------------------------------------------------


## counted が偽の引き(手番の始めの1枚)は、相手のドローに反応する効果(ハウンド)へ数えない。
func draw(side: int, amount: int, counted := true) -> void:
	var before: int = hand[side].size()
	for i in amount:
		_draw_one(side)
	hand_changed.emit(side)
	var drawn: int = hand[side].size() - before
	if drawn > 0:
		cards_drawn.emit(side, drawn)
	if not counted:
		return
	var foe_side := other_side(side)
	var watchers := units(foe_side).filter(
		func(unit: CardInstance) -> bool:
			return not unit.effects_for(CardEnums.Trigger.ON_ENEMY_DRAW).is_empty()
	)
	if watchers.is_empty():
		return
	for i in drawn:
		for unit in watchers:
			if not unit.is_dead():
				_fire(foe_side, unit, CardEnums.Trigger.ON_ENEMY_DRAW, {})
	_cleanup_dead()


func _draw_one(side: int) -> void:
	var pile: Array = deck[side]
	if pile.is_empty():
		_deck_exhausted[side] = true
		return
	hand[side].append(pile.pop_front())
	if pile.is_empty():
		_deck_exhausted[side] = true


## `MatchDeckTop.playable_hand()` の位置の札を取り出す。山札の一番上なら山札から抜く(空になれば疲労の印を立てる)。
func _take_card(side: int, index: int) -> void:
	if index < hand[side].size():
		hand[side].remove_at(index)
	else:
		MatchDeckTop.take_top(self, side)
	hand_changed.emit(side)


func _shuffled(cards: Array) -> Array:
	var copy := cards.duplicate()
	for i in range(copy.size() - 1, 0, -1):
		var j := _rng.randi_range(0, i)
		var tmp: Variant = copy[i]
		copy[i] = copy[j]
		copy[j] = tmp
	return copy


# --- 場に出す -----------------------------------------------------------


func can_play(side: int, hand_index: int) -> bool:
	if _match_over or current_turn != side:
		return false
	var card := MatchDeckTop.card_at(self, side, hand_index)
	if card == null:
		return false
	# 砂術は盤面へ出ない(GameDesign.md 6章)。撃つのは cast_spell() の役目。
	if card.is_spell:
		return false
	if empty_slots(side).is_empty():
		return false
	return mana[side] >= play_cost(side, card)


## 実際に払うコスト(GameDesign.md 6章)。相手の砂時計の数で下がるカード・自分のHPが低いと下がるカード・最大マナが上限だと下がるカードと、
## 自分の場に砂術のコストを下げる駒がいるときの砂術・最大マナが上限のときに全体のコストを下げる駒がいるときの全カード、
## 相手の場にコストを上げる駒(トール)がいるときの全カードだけが元のコストと違う。上がるぶんは下がるぶんと足し引きし、下がったなら `MIN_COST` を下回らない。
func play_cost(side: int, card: CardData) -> int:
	var down := card.cost_down_per_enemy_unit * units(other_side(side)).size()
	if card.cost_down_low_hp > 0 and int(hp[side]) <= card.cost_down_hp_threshold:
		down += card.cost_down_low_hp
	if card.cost_down_full_mana > 0 and int(max_mana[side]) >= MAX_MANA:
		down += card.cost_down_full_mana
	if card.is_spell:
		for unit in units(side):
			down += unit.spell_cost_down()
	down += CardEarlyBellEffects.full_mana_cost_down(self, side)
	var up := CardSealEffects.toll(self, side)
	return card.cost + up if down <= 0 else maxi(card.cost - down + up, MIN_COST)


## 手札の1枚を場の空き枠へ出す。埋まっている枠へは出せない(上書き設置は行わない)。
## target は ENEMY_UNIT を対象に取る設置効果のための指定 {"side":..., "slot":...}。
func play_card(side: int, hand_index: int, slot: int, target: Dictionary = {}) -> bool:
	if not can_play(side, hand_index):
		return false
	if slot < 0 or slot >= BOARD_SIZE:
		return false
	if board[side][slot] != null:
		return false
	var card := MatchDeckTop.card_at(self, side, hand_index)
	mana[side] -= play_cost(side, card)
	_take_card(side, hand_index)
	mana_changed.emit(side, mana[side], max_mana[side])
	var unit := CardInstance.new(card)
	if unit.has_keyword(CardEnums.Keyword.QUICK):
		unit.summoned_this_turn = false
	board[side][slot] = unit
	unit_played.emit(side, slot)
	board_changed.emit(side)
	_fire(side, unit, CardEnums.Trigger.ON_PLAY, target)
	# 持ち場を入れ替えて去った駒(トレイター)は、出たことにならない。
	if board[side][slot] == unit:
		CardPourSandEffects.fire_entered(self, side, slot)
	_cleanup_dead()
	return true


# --- 砂術 ---------------------------------------------------------------


## 砂術を撃てるか(GameDesign.md 6章)。**空き枠を要求しない**のが砂時計との違い。
func can_cast(side: int, hand_index: int) -> bool:
	if _match_over or current_turn != side:
		return false
	var card := MatchDeckTop.card_at(self, side, hand_index)
	if card == null or not card.is_spell:
		return false
	return mana[side] >= play_cost(side, card) and CardCastRules.castable(self, side, card)


## 手札の砂術を1枚撃つ。盤面へは置かず、効果を解決して墓地へ積む。
## target は対象を1体取る効果のための指定 {"side":..., "slot":...}。
func cast_spell(side: int, hand_index: int, target: Dictionary = {}) -> bool:
	if not can_cast(side, hand_index):
		return false
	var card := MatchDeckTop.card_at(self, side, hand_index)
	mana[side] -= play_cost(side, card)
	_take_card(side, hand_index)
	mana_changed.emit(side, mana[side], max_mana[side])
	graveyard[side].append(card)
	spell_cast.emit(side, card)
	# 盤面に置かない CardInstance をその場で作って既存の解決経路へ流す。
	# _slot_of() が -1 を返すため、光の筋の出どころは陣地側になる(余砂と同じ)。
	_fire(side, CardInstance.new(card), CardEnums.Trigger.ON_PLAY, target)
	_cleanup_dead()
	_fire_own_spell(side)
	CardPeekEffects.fire_foe_spell(self, side, card)
	return true


## 自分の砂術に反応する駒(詠砂の刻)を、砂術を解決し終えた後に発火する。
func _fire_own_spell(side: int) -> void:
	for unit in units(side):
		if not unit.is_dead() and not unit.effects_for(CardEnums.Trigger.ON_OWN_SPELL).is_empty():
			_fire(side, unit, CardEnums.Trigger.ON_OWN_SPELL, {})
	_cleanup_dead()


# --- 反転 ---------------------------------------------------------------


func can_flip(side: int, slot: int) -> bool:
	if _match_over or current_turn != side or flip_disabled:
		return false
	if CardSealEffects.flip_locked(self, side):
		return false
	var unit: CardInstance = board[side][slot]
	return unit != null and unit.can_flip()


## 反転する。マナは不要。1体につき1ターン1回、出したターンは反転できない。
func flip(side: int, slot: int) -> bool:
	if not can_flip(side, slot):
		return false
	var unit: CardInstance = board[side][slot]
	unit.flip()
	unit.flipped_this_turn = true
	unit_flipped.emit(side, slot)
	_resolve_flipped(side, unit)
	_cleanup_dead()
	return true


# --- 反転権 ---------------------------------------------------------------


## 反転権が使えるか。**通常の反転(1体1ターン1回・出したターンは不可)を無視する**
## ため、`can_flip()` は見ない。自分の手番であること・残り回数があること・
## 対象の枠に砂時計がいることだけを見る。**公開しない**——MatchState は既に
## gdlint の公開メソッド上限へ張り付いているため(11章)、コインと同じく
## `use_flip_right()` の戻り値だけで「使えたか」を判断させる。UI側で対象を
## 選ぶ前の判定(押した枠に駒がいるか)は盤面を直接読めば足りる。
func _can_use_flip_right(side: int, target_side: int, slot: int) -> bool:
	if _match_over or current_turn != side or CardSealEffects.flip_locked(self, side):
		return false
	if int(flip_right_remaining.get(side, 0)) <= 0:
		return false
	if slot < 0 or slot >= BOARD_SIZE:
		return false
	var unit: CardInstance = board[target_side][slot]
	# 「反転できない」は駒の性質のため反転権でも覆せない(GameDesign.md 6章)。
	return unit != null and unit.flippable()


## 反転権を使う。敵味方問わず1体を反転させる。マナは不要。
func use_flip_right(side: int, target_side: int, slot: int) -> bool:
	if not _can_use_flip_right(side, target_side, slot):
		return false
	flip_right_remaining[side] = int(flip_right_remaining[side]) - 1
	var unit: CardInstance = board[target_side][slot]
	unit.flip()
	flip_right_used.emit(side, target_side, slot)
	_resolve_flipped(target_side, unit)
	_cleanup_dead()
	return true


## 反転した後始末。**通常の反転・反転権・効果による反転(`CardEffectResolver` の SWAP_STATS)が
## すべてここを通る**(GameDesign.md 6章「反転は、誰がどう起こしても反転である」)。
## 持ち主の側で反転トリガーを発動させる。**1体1ターン1回の印は通常の反転(`flip()`)だけが付ける**——
## 反転権と逆さ砂はその制限の外で返す手段であり、印を付けると手の反転を奪ってしまうため。体力0で砕くのは
## 呼び出し側の `_cleanup_dead()` に任せる——逆さ砂のように反転の後へ総量を足す効果が
## 続くとき、その途中で砕いてはいけないため。
func _resolve_flipped(side: int, unit: CardInstance) -> void:
	flips_this_turn[side] = int(flips_this_turn.get(side, 0)) + 1
	_fire(side, unit, CardEnums.Trigger.ON_FLIP, {})
	var maestro := _flip_echoer(side)
	if maestro != null and not unit.effects_for(CardEnums.Trigger.ON_FLIP).is_empty():
		flip_trigger_echoed.emit(side, board[side].find(maestro), board[side].find(unit))
		_fire(side, unit, CardEnums.Trigger.ON_FLIP, {})
	# 相手の反転への反応(レゾナンス)。返した駒がさらに相手側を反応させるため、
	# 効果側は「攻撃力が体力より多い」駒だけを返す(返すと条件から外れ、連鎖が必ず止まる)。
	var foe_side := other_side(side)
	for other in units(foe_side):
		if not other.is_dead():
			_fire(foe_side, other, CardEnums.Trigger.ON_ENEMY_FLIP, {})


# --- 戦闘 ---------------------------------------------------------------


## 守護を持つ砂時計がいる間は、その砂時計しか攻撃できない(GameDesign.md 6章)。
## 攻撃する側の場に抜け道がいる間は守護を数えない。
func attackable_slots(defender_side: int) -> Array:
	var guards: Array = []
	var others: Array = []
	var slots: Array = board[defender_side]
	for i in slots.size():
		var unit: CardInstance = slots[i]
		if unit == null:
			continue
		if unit.has_keyword(CardEnums.Keyword.GUARD):
			guards.append(i)
		others.append(i)
	if _ignores_guard(other_side(defender_side)):
		return others
	return guards if not guards.is_empty() else others


## `attacker` を渡すと、その駒がこのターン相手プレイヤーを攻撃できない(スクワイア・籠手)ことも見る。
func can_attack_player(side: int, attacker: CardInstance = null) -> bool:
	if attacker != null and attacker.face_barred:
		return false
	if _ignores_guard(side):
		return true
	for unit in units(other_side(side)):
		if unit.has_keyword(CardEnums.Keyword.GUARD):
			return false
	return true


## 自分の砂時計の反転トリガーを2回にする駒(マエストロ)。いなければ null。
func _flip_echoer(side: int) -> CardInstance:
	for unit: CardInstance in units(side):
		if unit.doubles_flip_triggers() and not unit.is_dead():
			return unit
	return null


func _ignores_guard(side: int) -> bool:
	return units(side).any(func(unit: CardInstance) -> bool: return unit.ignores_guard())


func can_attack(side: int, slot: int, target_slot: int) -> bool:
	if _match_over or current_turn != side:
		return false
	var unit: CardInstance = board[side][slot]
	if unit == null or not unit.can_attack():
		return false
	if target_slot < 0:
		return can_attack_player(side, unit)
	return attackable_slots(other_side(side)).has(target_slot)


## 攻撃する。target_slot が -1 なら相手プレイヤーへの攻撃。
func attack(side: int, slot: int, target_slot: int) -> bool:
	if not can_attack(side, slot, target_slot):
		return false
	var attacker: CardInstance = board[side][slot]
	attacker.attacks_this_turn += 1
	attack_performed.emit(side, slot, target_slot)
	if target_slot < 0:
		var power := CardDuelEffects.strike_power(attacker)
		damage_player(other_side(side), power)
		_lifesteal(side, attacker, power)
		_fire_attacked(side, attacker)
		return true
	var defender: CardInstance = board[other_side(side)][target_slot]
	_resolve_unit_combat(side, slot, target_slot, -1, true)
	_cleanup_dead()
	CardDuelEffects.fire_attack_kill(self, side, attacker, defender)
	_fire_attacked(side, attacker)
	return true


## 攻撃したときに働く効果(スパーク。GameDesign.md 6章)。戦闘を解決し終えた後、攻撃した駒が砕けていなければ働く。
func _fire_attacked(side: int, attacker: CardInstance) -> void:
	if _match_over or attacker.is_dead() or not board[side].has(attacker):
		return
	if attacker.effects_for(CardEnums.Trigger.ON_ATTACK).is_empty():
		return
	_fire(side, attacker, CardEnums.Trigger.ON_ATTACK, {})
	_cleanup_dead()


## 通常は攻撃側の相手の駒と戦う。`foe_side` を渡すと、その側の駒と戦う(相手の駒どうしを戦わせる同士討ち)。
## `real_attack` は自分の攻撃として戦うとき(攻撃を和らげるフェンサーが働く)。戦わせる効果・同士討ちでは偽。
func _resolve_unit_combat(
	side: int, slot: int, target_slot: int, foe_side := -1, real_attack := false
) -> void:
	if foe_side < 0:
		foe_side = other_side(side)
	var attacker: CardInstance = board[side][slot]
	var defender: CardInstance = board[foe_side][target_slot]
	# **双方に同じ倍率がかかるため、相打ちの対称性は崩れない**(GameDesign.md 27章)。
	# 倍撃(コンボ系カード。GameDesign.md 6章。`strike_power()`)は持っている側だけに掛かるため、
	# clash_damage_multiplier と違い相打ちの対称性を崩す非対称な強化になる。
	var attacker_power := CardDuelEffects.strike_power(attacker) * clash_damage_multiplier
	var defender_power := CardDuelEffects.strike_power(defender) * clash_damage_multiplier
	# 総量で付く毒砂(ミドル)は、受けた後に見ると反撃で変わった総量で判定してしまう。
	var attacker_poison := attacker.has_keyword(CardEnums.Keyword.POISON)
	var defender_poison := defender.has_keyword(CardEnums.Keyword.POISON)
	if real_attack:
		defender_power = CardDuelEffects.after_recoil_cut(attacker, defender_power)
	var defender_health := defender.health
	var attacker_health := attacker.health
	# 硝子が割れたかどうかは、削られたかどうかでは分からない(どちらも与ダメージ0)。
	# 受ける前の状態を控えておき、消えていたら膜が吸ったものとして知らせる。
	var defender_glass := defender.glass_intact
	var attacker_glass := attacker.glass_intact
	var dealt_to_defender := defender.take_damage(attacker_power)
	var dealt_to_attacker := attacker.take_damage(defender_power)
	if dealt_to_defender > 0:
		unit_damaged.emit(foe_side, target_slot, dealt_to_defender)
	elif defender_glass and not defender.glass_intact:
		unit_shielded.emit(foe_side, target_slot)
	if dealt_to_attacker > 0:
		unit_damaged.emit(side, slot, dealt_to_attacker)
	elif attacker_glass and not attacker.glass_intact:
		unit_shielded.emit(side, slot)
	_apply_pierce(attacker, foe_side, attacker_power, defender_health, dealt_to_defender)
	_apply_pierce(defender, side, defender_power, attacker_health, dealt_to_attacker)
	_lifesteal(side, attacker, dealt_to_defender)
	_lifesteal(foe_side, defender, dealt_to_attacker)
	if dealt_to_defender > 0 and attacker_poison:
		defender.health = 0
		unit_poisoned.emit(foe_side, target_slot)
	if dealt_to_attacker > 0 and defender_poison:
		attacker.health = 0
		unit_poisoned.emit(side, slot)
	CardMirrorEffects.note_slayers(attacker, defender)
	# 被弾は毒砂まで解決してから。ここで生きている駒だけが発動できる。
	# 戦闘のダメージだけが、与えてきた相手の駒を運ぶ(パリィ。効果によるダメージは運ばない)。
	_resolve_damaged(foe_side, defender, dealt_to_defender, {"damager": attacker})
	_resolve_damaged(side, attacker, dealt_to_attacker, {"damager": defender})
	_fire_dealt(side, attacker, dealt_to_defender)
	_fire_dealt(foe_side, defender, dealt_to_attacker)
	CardDuelEffects.fire_survived(self, side, attacker)
	CardDuelEffects.fire_survived(self, foe_side, defender)


## 貫通:砂時計の体力を超えた分が相手プレイヤーへ抜ける。
func _apply_pierce(
	unit: CardInstance, foe_side: int, power: int, target_health: int, dealt: int
) -> void:
	if dealt <= 0 or not unit.has_keyword(CardEnums.Keyword.PIERCE):
		return
	var excess: int = power - target_health
	if excess > 0:
		damage_player(foe_side, excess)


func _lifesteal(side: int, unit: CardInstance, amount: int) -> void:
	if amount <= 0 or not unit.has_keyword(CardEnums.Keyword.LIFESTEAL):
		return
	heal_player(side, amount)


# --- ダメージ・破壊 -----------------------------------------------------


func damage_player(side: int, amount: int) -> void:
	if amount <= 0 or _match_over:
		return
	hp[side] = maxi(hp[side] - amount, 0)
	hp_changed.emit(side, hp[side])
	if hp[side] <= 0:
		_finish(other_side(side), EndReason.HP_DEPLETED)
		return
	_refresh_held_keywords()
	_fire_hp_lost(side)


## 自分がHPを失ったときに働く効果(イグニス。GameDesign.md 6章)。ダメージでも代償でも、1回の減少ごとに1回。
func _fire_hp_lost(side: int) -> void:
	for unit: CardInstance in units(side):
		if not unit.is_dead() and not unit.effects_for(CardEnums.Trigger.ON_OWN_HP_LOST).is_empty():
			_fire(side, unit, CardEnums.Trigger.ON_OWN_HP_LOST, {})


func heal_player(side: int, amount: int) -> void:
	if amount <= 0:
		return
	hp[side] = mini(hp[side] + amount, int(hp_max.get(side, INITIAL_HP)))
	hp_changed.emit(side, hp[side])
	_refresh_held_keywords()


## 戦闘で相手の砂時計へダメージを与えたときに働く効果(リーチ。汲砂の刻)。生きている駒だけが働く。
func _fire_dealt(side: int, unit: CardInstance, dealt: int) -> void:
	if dealt <= 0 or unit.is_dead():
		return
	if not unit.effects_for(CardEnums.Trigger.ON_DEAL_DAMAGE).is_empty():
		_fire(side, unit, CardEnums.Trigger.ON_DEAL_DAMAGE, {"dealt": dealt})


## 落砂(GameDesign.md 6章):砂を1粒落とす**直前**に発動する。
## 落とす前なのは、その1粒で壊れる駒にも最後の1回を働かせるため
## (壊れたあとは余砂が受け持つ)。
## 効果の解決はすべてここを通す。**発火したことを1箇所で数えられる**ようにするため
## (呼び出し側へ数える処理を配ると、トリガーを足すたびに書き漏らす)。
func _fire(side: int, unit: CardInstance, trigger: int, hint: Dictionary) -> void:
	if not unit.effects_for(trigger).is_empty():
		trigger_fired.emit(side, trigger)
	_effects.resolve(side, unit, trigger, hint)


func _resolve_turn_end_effects(side: int, picks: Array) -> void:
	for slot in BOARD_SIZE:
		var unit: CardInstance = board[side][slot]
		if unit == null:
			continue
		_fire(side, unit, CardEnums.Trigger.ON_TURN_END, TurnEndPicks.hint(self, side, slot, picks))
	_cleanup_dead()


## 被弾(GameDesign.md 6章):実際に砂を削れたときだけ発動する。
## 硝子が吸った場合(dealt == 0)は発動せず、砕けた駒は余砂が受け持つ。
## hint の "damager" は戦闘でダメージを与えてきた駒(`EffectTarget.DAMAGING_FOE` が読む)。
func _resolve_damaged(side: int, unit: CardInstance, dealt: int, hint := {}) -> void:
	if dealt <= 0 or unit.is_dead():
		return
	_fire(side, unit, CardEnums.Trigger.ON_DAMAGED, hint)


## 砂時計へダメージを与える(設置効果などから使う)。
func damage_unit(side: int, slot: int, amount: int) -> void:
	var unit: CardInstance = board[side][slot]
	if unit == null:
		return
	var had_glass := unit.glass_intact
	var dealt := unit.take_damage(amount)
	if dealt > 0:
		unit_damaged.emit(side, slot, dealt)
	elif had_glass and not unit.glass_intact:
		unit_shielded.emit(side, slot)
	_resolve_damaged(side, unit, dealt)


func destroy_unit(side: int, slot: int) -> void:
	var unit: CardInstance = board[side][slot]
	if unit == null:
		return
	unit.health = 0
	_destroy_unit(side, slot)


func _destroy_unit(side: int, slot: int) -> void:
	var unit: CardInstance = board[side][slot]
	if unit == null:
		return
	board[side][slot] = null
	CardSealEffects.refresh_cages(self)
	graveyard[CardTurncoatEffects.card_owner(unit, side)].append(CardMirrorEffects.card_of(unit))
	# 紋章の出どころ(DEATH)を紐づけるため、砕けた枠を hint で運ぶ
	# (Architecture.md 4.0節)。対象の絞り込み(hint.has("slot"))とは
	# 別のキーのため、通常の対象選択には影響しない。
	_fire(side, unit, CardEnums.Trigger.ON_DEATH, {"death_slot": slot})
	unit_destroyed.emit(side, slot, unit.data)
	# 同時に砕ける駒(相打ち・全体ダメージ)は反応させない。総量を足す効果で
	# 体力0の駒が息を吹き返すと、同じ一撃で砕けたはずの駒だけが残ってしまうため。
	for other in units(side):
		if not other.is_dead():
			_fire(side, other, CardEnums.Trigger.ON_ALLY_DEATH, {})


func _cleanup_dead() -> void:
	for side in [Side.A, Side.B]:
		for slot in BOARD_SIZE:
			var unit: CardInstance = board[side][slot]
			if unit != null and unit.is_dead():
				_destroy_unit(side, slot)
	# 両側の砕けた駒を片づけてから数える(片側ずつだと、相手の砕けた駒を数に入れたままになる)。
	_refresh_held_keywords()
	for side in [Side.A, Side.B]:
		board_changed.emit(side)


## 盤面やHPで決まる条件付きのキーワードを、いまの状態で決め直す。ホールドの静止は、相手の砂時計が自分の砂時計
## (その駒を含む)より多いあいだだけ、チェイサーの疾走は、相手のHPが上限以下のあいだだけ持つ。
## 盤面が変わる処理はどれも `_cleanup_dead()` を、HPが変わる処理は `damage_player()` / `heal_player()` を通る。
func _refresh_held_keywords() -> void:
	for side in [Side.A, Side.B]:
		var foes := units(other_side(side)).size()
		var own := units(side).size()
		var foe_hp := int(hp.get(other_side(side), INITIAL_HP))
		for unit: CardInstance in units(side):
			unit.held_still = unit.data.still_while_outnumbered and foes > own
			var quick_hp := unit.data.quick_while_foe_hp_at_most
			unit.held_quick = quick_hp >= 0 and foe_hp <= quick_hp
	CardSealEffects.refresh_cages(self)


func _finish(p_winner: int, reason: int) -> void:
	if _match_over:
		return
	_match_over = true
	winner = p_winner
	end_reason = reason
	match_ended.emit(p_winner)
