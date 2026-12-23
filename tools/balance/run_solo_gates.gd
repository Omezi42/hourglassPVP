extends SceneTree
## 関門・主の難しさの測定(GameDesign.md 27章「難しさ」、Architecture.md 10.15節)。15の相手 × 3つの強さを、
## プリセットのデッキを持ったCPUに挑ませ、勝率を出す。対局の規則は本番と同じ `SoloBattleRules` で当てる。
##
##   Godot --headless --path . --script tools/balance/run_solo_gates.gd -- games=200 seed=1 \
##       only=race,hasty levels=1,2,3 player=normal hp=race:-4 out=logs/solo_gates.md
##
## - `player` は挑む側のCPUの思考レベル(beginner / normal / expert。既定は normal)。相手の強さが変わる
##   ぶんだけ勝率が動くよう、挑む側は固定する
## - `hp=<id>:<量>` で、相手のHPの増減を `.tres` の値の代わりに試す(カンマ区切り)
## - 使うデッキは相手の作戦を除くプリセットから等確率
## - 主は上級だけ。重いので、`only` で分けて同時に走らせる

const PLAYER_LEVELS := {
	"beginner": CardCpuStrategy.Difficulty.BEGINNER,
	"normal": CardCpuStrategy.Difficulty.NORMAL,
	"expert": CardCpuStrategy.Difficulty.EXPERT,
}
const MINE := MatchState.Side.A

var _rng := RandomNumberGenerator.new()
var _player := CardCpuStrategy.Difficulty.NORMAL


func _init() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := _parse_args()
	var games := int(args.get("games", "100"))
	_rng.seed = int(args.get("seed", "1"))
	_player = PLAYER_LEVELS[args.get("player", "normal")]
	var only := str(args.get("only", "")).split(",", false)
	var levels := str(args.get("levels", "1,2,3")).split(",", false)
	var trials := {}
	for pair in str(args.get("hp", "")).split(",", false):
		trials[pair.get_slice(":", 0)] = int(pair.get_slice(":", 1))
	var lines: Array[String] = ["| 相手 | HP | 初級 | 中級 | 上級 | 手番 |", "|---|---|---|---|---|---|"]
	for gate in SoloGateLibrary.all_gates() + SoloGateLibrary.all_bosses():
		if not only.is_empty() and gate.id not in only:
			continue
		var tested: SoloGateData = gate.duplicate()
		tested.foe_hp_bonus = trials.get(gate.id, gate.foe_hp_bonus)
		lines.append(_row(tested, levels, games))
		printerr(lines.back())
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
		var wins := 0
		for i in games:
			var result := _fight(gate, level)
			wins += int(result.x == 1)
			turns += result.y
		played += games
		row += " %.0f%% |" % (100.0 * wins / games)
	return row + " %.1f |" % (float(turns) / maxi(played, 1))


## 1局。`x` は勝ったか、`y` は自分の手番の数。
func _fight(gate: SoloGateData, level: SoloChallenge.Level) -> Vector2i:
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
	own_cpu.difficulty = _player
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
