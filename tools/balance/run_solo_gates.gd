extends SceneTree
## 関門・主の難しさの測定(GameDesign.md 27章、Architecture.md 10.15節)。15の相手 × 3つの強さへ、
## プリセットのデッキを持ったCPUを挑ませ、勝率を出す。対局の規則は本番と同じ `SoloBattleRules` で当てる。
##
##   Godot --headless --path . --script tools/balance/run_solo_gates.gd -- games=100 seed=1 \
##       only=race,hasty levels=1,2,3 hp=race:-2:-6 out=logs/solo_gates.md
##
## - 挑む側のCPUは強さごとに変え、2つあるときは平均を出す(`CHALLENGERS`)。実際に遊ぶ人は中級のCPUに近く
##   (BalanceReport_v5.md 14章)、初級にはそれより不慣れな人、上級には慣れた人が挑むため
## - `hp=<id>:<量>:<量>…` で、相手のHPの増減を `.tres` の値の代わりに試す(カンマ区切り。1つずつ行になる)
## - 使うデッキは相手の作戦を除くプリセットから等確率
## - 主は上級だけ。重いので、`only` で分けて同時に走らせる
## - `RAW <id> <HP> <強さ> <挑む側> <勝ち> <局数>` を標準エラーへ出す(HPと勝率の関係を引くため)

const CHALLENGERS := {
	SoloChallenge.Level.BEGINNER:
	[CardCpuStrategy.Difficulty.BEGINNER, CardCpuStrategy.Difficulty.NORMAL],
	SoloChallenge.Level.NORMAL: [CardCpuStrategy.Difficulty.NORMAL],
	SoloChallenge.Level.EXPERT:
	[CardCpuStrategy.Difficulty.NORMAL, CardCpuStrategy.Difficulty.EXPERT],
}
const MINE := MatchState.Side.A

var _rng := RandomNumberGenerator.new()


func _init() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := _parse_args()
	var games := int(args.get("games", "100"))
	_rng.seed = int(args.get("seed", "1"))
	var only := str(args.get("only", "")).split(",", false)
	var levels := str(args.get("levels", "1,2,3")).split(",", false)
	var trials := {}
	for pair in str(args.get("hp", "")).split(",", false):
		var parts := pair.split(":")
		trials[parts[0]] = Array(parts.slice(1)).map(func(one: String) -> int: return int(one))
	var lines: Array[String] = ["| 相手 | HP | 初級 | 中級 | 上級 | 手番 |", "|---|---|---|---|---|---|"]
	for gate in SoloGateLibrary.all_gates() + SoloGateLibrary.all_bosses():
		if not only.is_empty() and gate.id not in only:
			continue
		for hp: int in trials.get(gate.id, [gate.foe_hp_bonus]):
			var tested: SoloGateData = gate.duplicate()
			tested.foe_hp_bonus = hp
			lines.append(_row(tested, levels, games))
			print(lines.back())
	var out: String = args.get("out", "")
	if not out.is_empty():
		var file := FileAccess.open(out, FileAccess.WRITE)
		file.store_string("\n".join(lines) + "\n")
	quit()


func _row(gate: SoloGateData, levels: PackedStringArray, games: int) -> String:
	var row := "| %s | %+d |" % [gate.display_name, gate.foe_hp_bonus]
	var turns := 0
	var played := 0
	for level in SoloChallenge.LEVELS:
		if str(level) not in levels or (gate.is_boss() and level != SoloChallenge.Level.EXPERT):
			row += " — |"
			continue
		var rate := 0.0
		for challenger: CardCpuStrategy.Difficulty in CHALLENGERS[level]:
			var wins := 0
			for i in games:
				var result := _fight(gate, level, challenger)
				wins += result.x
				turns += result.y
			played += games
			rate += float(wins) / games / CHALLENGERS[level].size()
			var raw := [gate.id, gate.foe_hp_bonus, level, challenger, wins, games]
			printerr("RAW %s %d %d %d %d %d" % raw)
		row += " %.0f%% |" % (100.0 * rate)
	return row + " %.1f |" % (float(turns) / maxi(played, 1))


## 1局。`x` は勝ったか、`y` は自分の手番の数。
func _fight(
	gate: SoloGateData, level: SoloChallenge.Level, challenger: CardCpuStrategy.Difficulty
) -> Vector2i:
	var decks := CardCpuDecks.deck_ids().filter(
		func(id: String) -> bool: return id != gate.cpu_deck
	)
	var own := CardCpuDecks.deck_of(decks[_rng.randi_range(0, decks.size() - 1)])
	var challenge := SoloChallenge.at_gate(gate, level, own)
	var foe := MatchState.other_side(MINE)
	var state := MatchState.new()
	state.start_match(
		SoloBattleRules.own_deck(challenge),
		SoloBattleRules.foe_deck(challenge),
		MINE,
		_rng.randi_range(1, 1 << 30),
		MatchState.COIN_ENABLED,
		true
	)
	var rules := SoloBattleRules.new()
	rules.apply(state, MINE, challenge)
	var own_cpu := CardCpuStrategy.new()
	own_cpu.difficulty = challenger
	var foe_cpu := CardCpuStrategy.new()
	foe_cpu.difficulty = challenge.difficulty()
	state.mulligan(MINE, own_cpu.choose_mulligan(state, MINE))
	state.mulligan(foe, foe_cpu.choose_mulligan(state, foe))
	while not state.is_match_over():
		var side := state.current_turn
		(own_cpu if side == MINE else foe_cpu).take_turn(state, side)
	var result := Vector2i(int(state.winner == MINE), SoloBattleRules.own_turns(state))
	state.free()
	return result


func _parse_args() -> Dictionary:
	var parsed := {}
	for token in OS.get_cmdline_user_args():
		parsed[token.get_slice("=", 0)] = token.get_slice("=", 1)
	return parsed
