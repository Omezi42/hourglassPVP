extends SceneTree
## とどめ問題ショート用の「しっかり考えないと解けない」問題を探し、--out= のJSONへ足す。
## 盤面をランダムに組み、総当たり(puzzle_solver.gd)で最大打点を測って相手HPをそれに合わせ
## (=最善手順でしか届かず、届けばぴったり0になる)、難しさの基準を満たすものだけを残す。
##
## ふだんは make_short.py forge <問数>(とどめ問題)/ forge-endless <問数>(エンドレス)から並列で回し、
## 結果を tools/shorts/puzzles.json / data/endless_puzzles.json へまとめる。
##   godot --headless --path . --script res://tools/shorts/puzzle_forge.gd --
##     --count=3 --seed=1 --out=<json> [--tries=<試行の上限>]
## 問題集をいまのルールで測り直す: -- --recheck --out=<json>

const Solver := preload("res://tools/shorts/puzzle_solver.gd")
const BOOK_PATH := "res://tools/shorts/puzzles.json"
## エンドレスの問題集。とどめ問題(今日の1問)と重ならないよう、どちらへ足すときも両方の盤面を避ける。
const ENDLESS_BOOK_PATH := EndlessPuzzles.BOOK_PATH
const MAX_TRIES := 4000
## 合格する問題は数千局面で解き切れる。これを超える盤面は打ち切りまで回しても大半が落ちるため、早めに見切る。
const NODE_BUDGET := 8000
## 測り直しでは、いまある問題を途中で見切って落とさない。
const RECHECK_NODE_BUDGET := 60000

## 難しさの基準。でたらめに指して勝てる確率・勝ちに繋がる初手の割合が小さく、手数が多いこと。
const MAX_P_RANDOM := 0.02
const MAX_GOOD_FIRST_RATIO := 0.3
const MIN_LEN := 4
## 正解の再生が長くなりすぎない手数と、考える時間に出す効果の説明の行数の上限。
const MAX_LEN := 7
const MAX_LEGEND := 4
## 見て数えられる規模に収める(動画の5秒で盤面を読めること)。
const MIN_DAMAGE := 5
const MAX_DAMAGE := 20
## 盤面に置く数(自分の駒・相手の駒・手札)と、それを選ぶ重み。重みは見つかった問題の割合に合わせる。
## 載っていない組み合わせは、解き切るのに時間がかかるうえ基準をほとんど通らない。
const SHAPES := {
	Vector3i(2, 1, 1): 3.0,
	Vector3i(2, 1, 2): 3.0,
	Vector3i(3, 1, 1): 3.0,
	Vector3i(2, 2, 1): 2.0,
	Vector3i(2, 3, 1): 2.0,
	Vector3i(2, 1, 3): 1.0,
	Vector3i(2, 2, 2): 1.0,
}
const MANA := Vector2i(1, 5)
const GUARD_CHANCE := 0.5
const MAX_WOUND := 2
const HINT := "このターンで相手のHPをちょうど0にしよう"
## 問題に使わない効果。総当たりは山札と墓地を持たず、相手のHPを仮の値にして測るため、下のどれかで結果が変わるものは正しく測れない。
const UNFIT_EFFECTS := [
	# 引く・山札を見る(並びで変わる)
	CardEnums.EffectType.DRAW,
	CardEnums.EffectType.TUTOR_SPELL,
	CardEnums.EffectType.MILL_DECK,
	CardEnums.EffectType.PEEK_KEEP_OR_MILL,
	CardEnums.EffectType.PEEK_PICK_TO_HAND,
	CardEnums.EffectType.REVEAL_RAISE_SAND,
	CardEnums.EffectType.REVEAL_PLAY_OR_HAND,
	CardEnums.EffectType.MILL_TAKE_BEST_UNIT,
	CardEnums.EffectType.MILL_SPELL_DAMAGE,
	CardEnums.EffectType.PLAY_DECK_TOP,
	CardEnums.EffectType.WIN_IF_DECK_EMPTY,
	CardEnums.EffectType.ADD_TOTAL_PER_SAME_PLAYED,
	CardEnums.EffectType.ADD_CARD_NEAR_DECK_TOP,
	# 墓地
	CardEnums.EffectType.ADD_TOTAL_PER_GRAVE,
	CardEnums.EffectType.RECOVER_FROM_GRAVE,
	CardEnums.EffectType.REVIVE_FROM_GRAVE,
	CardEnums.EffectType.RECOVER_SPELL_FROM_GRAVE,
	CardEnums.EffectType.RECAST_SPELL,
	CardEnums.EffectType.DAMAGE_PLAYER_PER_GRAVE_SPELL,
	# ランダム
	CardEnums.EffectType.DESTROY_RANDOM_BY_EXCESS,
	CardEnums.EffectType.REVIVE_RANDOM_ALL,
	CardEnums.EffectType.DAMAGE_RANDOM_UNITS_BY_HP_GAP,
	CardEnums.EffectType.PLAY_RANDOM_FROM_HAND,
	CardEnums.EffectType.SPEND_MANA_DAMAGE_RANDOM,
	# 相手の手札と山札(問題では空)
	CardEnums.EffectType.COPY_FOE_TOP_TO_HAND,
	CardEnums.EffectType.COPY_FOE_HAND_RANDOM_TO_HAND,
	CardEnums.EffectType.COPY_FOE_HAND_PICK_TO_HAND,
	CardEnums.EffectType.PEEK_FOE_TOP_KEEP_OR_MILL,
	CardEnums.EffectType.REVEAL_FOE_HAND,
	CardEnums.EffectType.COPY_FOE_SPELL_TO_HAND,
	CardEnums.EffectType.FOE_HAND_RANDOM_TO_DECK_BOTTOM,
	# HPの回復と入れ替え(打点に関わらないか、相手のHPで変わる)
	CardEnums.EffectType.HEAL_PLAYER,
	CardEnums.EffectType.HEAL_PLAYER_PER_ENEMY_UNIT,
	CardEnums.EffectType.HEAL_PLAYER_HALF_HP_GAP,
	CardEnums.EffectType.INVERT_PLAYER_HP,
	CardEnums.EffectType.SWAP_PLAYER_HP,
	# 出す枠で変わる(総当たりは最初の空き枠へだけ出す)
	CardEnums.EffectType.DISTRIBUTE_TOTAL_BY_OWN_ATTACK,
]
const UNFIT_CONDITIONS := [
	CardEnums.ConditionScope.OWN_HP_BELOW_FOE,
	CardEnums.ConditionScope.OWN_GRAVE_AT_LEAST,
]

var _rng := RandomNumberGenerator.new()
var _units: Array[CardData] = []
var _guards: Array[CardData] = []
var _hand_pool: Array[CardData] = []


func _init() -> void:
	var count := 5
	var seed_value := 1
	var verbose := false
	var tries := MAX_TRIES
	var recheck := false
	var out_path := BOOK_PATH
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--count="):
			count = int(arg.trim_prefix("--count="))
		elif arg.begins_with("--seed="):
			seed_value = int(arg.trim_prefix("--seed="))
		elif arg.begins_with("--out="):
			out_path = arg.trim_prefix("--out=")
		elif arg.begins_with("--tries="):
			tries = int(arg.trim_prefix("--tries="))
		elif arg == "--verbose":
			verbose = true
		elif arg == "--recheck":
			recheck = true
	if recheck:
		_recheck(out_path)
		quit()
		return
	_rng.seed = seed_value
	_build_pools()
	var saved: Array = _load(out_path)
	var known := {}
	for entry in saved + _load(BOOK_PATH) + _load(ENDLESS_BOOK_PATH):
		known[_signature(entry["stage"])] = true
	var solver := Solver.new()
	solver.node_budget = NODE_BUDGET
	var added := 0
	var attempt := 0
	while added < count and attempt < tries:
		attempt += 1
		var stage := _random_stage()
		if known.has(_signature(_stage_dict(stage))) or legend_size(stage) > MAX_LEGEND:
			continue
		var started := Time.get_ticks_msec()
		var report := _evaluate(solver, stage)
		if verbose:
			print(
				(
					"試行%d  打点%d  局面%d  %dms  %s"
					% [
						attempt,
						stage.foe_hp,
						solver.nodes,
						Time.get_ticks_msec() - started,
						JSON.stringify(_metrics(report)) if not report.is_empty() else ""
					]
				)
			)
		if report.is_empty() or not _hard_enough(report):
			continue
		var entry := _entry(stage, report)
		saved.append(entry)
		known[_signature(entry["stage"])] = true
		added += 1
		print("#%d  hp=%d  %s" % [saved.size(), stage.foe_hp, JSON.stringify(entry["metrics"])])
		_save(out_path, saved)
	print("追加 %d 問(試行 %d)" % [added, attempt])
	quit()


## 問題集の全問を、いまのカードとルールで測り直す(--out の問題集を書き換える)。
## カードの調整やルールの変更で最大打点・正解手順・難しさが変わるため、使わないカードのある問題と基準を外れた問題は落とし、
## 残った問題は相手HP・手順・数値を更新する。番号が動くため、とどめ問題の問題集には使わない。
func _recheck(path: String) -> void:
	var solver := Solver.new()
	solver.node_budget = RECHECK_NODE_BUDGET
	var kept: Array = []
	var entries := _load(path)
	for entry in entries:
		var stage := PuzzleStageData.from_dict(entry["stage"], "forge")
		var unfit := unfit_ids(stage)
		if not unfit.is_empty():
			print("落とす(使わないカード %s): %s" % [unfit, _signature(entry["stage"])])
			continue
		var before := stage.foe_hp
		var report := _evaluate(solver, stage)
		if report.is_empty() or not _hard_enough(report):
			print(
				(
					"落とす(HP %d→%d %s): %s"
					% [
						before,
						stage.foe_hp,
						"基準の外" if report.is_empty() else JSON.stringify(_metrics(report)),
						_signature(entry["stage"])
					]
				)
			)
			continue
		if stage.foe_hp != before:
			print("直す(HP %d→%d): %s" % [before, stage.foe_hp, _signature(entry["stage"])])
		kept.append(_entry(stage, report))
	_save(path, kept)
	print("再検査 %d 問中 %d 問を残した" % [entries.size(), kept.size()])


## 最大打点を測って相手HPをそれに合わせ、難しさを解析する。基準の手前で落ちたら空を返す。
func _evaluate(solver: Solver, stage: PuzzleStageData) -> Dictionary:
	var damage := solver.max_damage(stage)
	stage.foe_hp = damage
	if damage < MIN_DAMAGE or damage > MAX_DAMAGE or not _few_good_first(solver):
		return {}
	return solver.analyze(stage)


func _entry(stage: PuzzleStageData, report: Dictionary) -> Dictionary:
	return {
		"stage": _stage_dict(stage), "solution": report["solution"], "metrics": _metrics(report)
	}


## `analyze()` は数十秒かかることがあるため、最大打点の探索で分かる初手の割合で先にふるう。
func _few_good_first(solver: Solver) -> bool:
	var ratio := float(solver.probe_good_first) / maxf(float(solver.probe_first), 1.0)
	return ratio <= MAX_GOOD_FIRST_RATIO


func _hard_enough(report: Dictionary) -> bool:
	var ratio := float(report["good_first"]) / maxf(float(report["first"]), 1.0)
	return (
		float(report["p_random"]) <= MAX_P_RANDOM
		and ratio <= MAX_GOOD_FIRST_RATIO
		and int(report["min_len"]) >= MIN_LEN
		and int(report["min_len"]) <= MAX_LEN
	)


func _metrics(report: Dictionary) -> Dictionary:
	return {
		"p_random": snappedf(float(report["p_random"]), 0.0001),
		"good_first": report["good_first"],
		"first": report["first"],
		"min_len": report["min_len"],
	}


## 撮影に向く(読める・結果が決まる)カードだけを使う(`usable()`)。
func _build_pools() -> void:
	for card in CardLibrary.all_cards():
		if not usable(card):
			continue
		if card.is_spell:
			_hand_pool.append(card)
			continue
		_units.append(card)
		if card.has_keyword(CardEnums.Keyword.GUARD):
			_guards.append(card)
		_hand_pool.append(card)


## 結果が、見えている盤面と手札だけで決まるカードか。
static func usable(card: CardData) -> bool:
	if card.quick_while_foe_hp_at_most > 0:
		return false
	for effect in card.effects:
		if effect.trigger == CardEnums.Trigger.ON_TURN_END or effect.random_target:
			return false
		if effect.effect_type in UNFIT_EFFECTS or effect.condition_scope in UNFIT_CONDITIONS:
			return false
	return true


## 盤面と手札に出てくるカードのうち、問題に使わないもの。
static func unfit_ids(stage: PuzzleStageData) -> Array:
	return (
		_cards_of(stage)
		. values()
		. filter(func(card: CardData) -> bool: return not usable(card))
		. map(func(card: CardData) -> String: return card.id)
	)


func _random_stage() -> PuzzleStageData:
	var stage := PuzzleStageData.new()
	stage.id = "forge"
	stage.title = "とどめ問題"
	stage.hint = HINT
	stage.own_hp = MatchState.INITIAL_HP
	stage.mana = _rng.randi_range(MANA.x, MANA.y)
	var shape: Vector3i = SHAPES.keys()[_rng.rand_weighted(PackedFloat32Array(SHAPES.values()))]
	stage.own_units = _random_rows(shape.x, false)
	stage.foe_units = _random_rows(shape.y, true)
	# 手札は払えるカードだけにする(出せないカードは迷わせる役にも立たない)。
	var affordable: Array[CardData] = []
	for card in _hand_pool:
		if card.cost <= stage.mana:
			affordable.append(card)
	var hand: Array[String] = []
	for i in shape.z:
		hand.append(_pick(affordable).id)
	stage.hand_ids = hand
	return stage


## 盤面の行。空き枠は "-"(`PuzzleStageData.parse_unit` が読めずに飛ばす)で表し、駒の位置を散らす。
func _random_rows(count: int, foe: bool) -> Array[String]:
	var rows: Array[String] = []
	for i in MatchState.BOARD_SIZE:
		rows.append("-")
	var slots := range(MatchState.BOARD_SIZE)
	for i in count:
		var slot: int = slots.pop_at(_rng.randi_range(0, slots.size() - 1))
		var card: CardData
		if foe and i == 0 and not _guards.is_empty() and _rng.randf() < GUARD_CHANCE:
			card = _pick(_guards)
		else:
			card = _pick(_units)
		var total := maxi(card.total_sand - _rng.randi_range(0, MAX_WOUND), 1)
		var health := _rng.randi_range(1, total)
		rows[slot] = "%s:%d:%d" % [card.id, health, total - health]
	return rows


func _pick(pool: Array[CardData]) -> CardData:
	return pool[_rng.randi_range(0, pool.size() - 1)]


func _stage_dict(stage: PuzzleStageData) -> Dictionary:
	return {
		"title": stage.title,
		"hint": stage.hint,
		"foe_hp": stage.foe_hp,
		"own_hp": stage.own_hp,
		"mana": stage.mana,
		"hand_ids": stage.hand_ids,
		"own_units": stage.own_units,
		"foe_units": stage.foe_units,
	}


func _signature(stage: Dictionary) -> String:
	return JSON.stringify(
		[stage["mana"], stage["hand_ids"], stage["own_units"], stage["foe_units"]]
	)


## 盤面と手札に出てくるカードのうち、効果の説明が要る(「効果なし」でない)ものの数。
static func legend_size(stage: PuzzleStageData) -> int:
	var count := 0
	for card in _cards_of(stage).values():
		if CardWords.as_text(card) != CardWords.SILENCED:
			count += 1
	return count


## 盤面と手札に出てくるカード(id → `CardData`)。
static func _cards_of(stage: PuzzleStageData) -> Dictionary:
	var cards := {}
	for row in stage.own_units + stage.foe_units:
		var parsed := PuzzleStageData.parse_unit(row)
		if not parsed.is_empty():
			cards[(parsed["card"] as CardData).id] = parsed["card"]
	for id in stage.hand_ids:
		cards[id] = CardLibrary.find_by_id(id)
	return cards


func _load(path: String) -> Array:
	if not FileAccess.file_exists(path):
		return []
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	return parsed if parsed is Array else []


func _save(path: String, entries: Array) -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(JSON.stringify(entries, "\t") + "\n")
	file.close()
