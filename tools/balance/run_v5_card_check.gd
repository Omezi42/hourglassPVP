extends SceneTree
## 1枚のカードの強さを測る。混成デッキ全体の平均勝率(run_v5_simulation.gd)では、
## 50種のプールから30枚を引くと1デッキに15種前後が入ってしまい、
## カード1枚の差が勝率へほとんど現れない。そこで
##
##   注目デッキ = そのカード2枚 + 残り28枚をランダム(注目カードを除く)
##   相手デッキ = 30枚すべてランダム(注目カードを除く)
##
## として直接ぶつけ、先手・後手を交互に入れ替えて測る。
##
## 使い方:
##   Godot --headless --path . --script tools/balance/run_v5_card_check.gd -- \
##       focus=hammer games=600 seed=42 cost=5 total=2
##
## cost / total を与えると、その値へ**メモリ上だけ**書き換えて測る(.tres は変えない)。
## `sweep=cost1,cost2,...` を与えると、その各コストで測って一覧にする。
## `effect=0 values=2,3,4` を与えると、効果0番の value をその各値にして測る。
## `with=id1,id2` を与えると、注目デッキへその相方も2枚ずつ入れて組み合わせを測る(相方はランダムな残りから外す)。

var _probe: CardWinRateProbe


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var args := _parse_args()
	var focus_id: String = args.get("focus", "")
	var games: int = int(args.get("games", "600"))
	var base_seed: int = int(args.get("seed", "42"))
	_probe = CardWinRateProbe.new()
	if args.has("with"):
		for id in str(args["with"]).split(","):
			_probe.partners.append(CardLibrary.find_by_id(id))
	var focus := CardLibrary.find_by_id(focus_id)
	if focus == null:
		printerr("unknown card id: ", focus_id)
		quit(1)
		return

	if args.has("total"):
		focus.total_sand = int(args["total"])
	var costs: Array = []
	if args.has("sweep"):
		for value in str(args["sweep"]).split(","):
			costs.append(int(value))
	else:
		costs.append(int(args.get("cost", str(focus.cost))))

	var totals: Array = []
	if args.has("totals"):
		for value in str(args["totals"]).split(","):
			totals.append(int(value))
	else:
		totals.append(focus.total_sand)

	var effect_index: int = int(args.get("effect", "-1"))
	if effect_index >= focus.effects.size():
		printerr("effect index out of range: ", effect_index)
		quit(1)
		return
	var values: Array = [null]
	if effect_index >= 0 and args.has("values"):
		values = []
		for value in str(args["values"]).split(","):
			values.append(int(value))

	print("=== %s の値付け検証(各%d戦)===" % [focus.display_name, games])
	print("効果: %s" % CardWords.as_text(focus))
	for cost in costs:
		for total in totals:
			for value in values:
				focus.cost = cost
				focus.total_sand = total
				var label := "コスト %d / 総量 %d" % [cost, total]
				if value != null:
					focus.effects[effect_index].value = value
					label += " / 効果%d の値 %d" % [effect_index, value]
				var rate := _probe.measure(focus, games, base_seed)
				print("  %s -> 勝率 %.1f%%" % [label, rate * 100.0])
				if _probe.behind_games > 0:
					print(
						(
							"    HPで負けているときに出した局: %d局で勝率 %.1f%%"
							% [
								_probe.behind_games,
								100.0 * _probe.behind_wins / _probe.behind_games,
							]
						)
					)
	quit()


func _parse_args() -> Dictionary:
	var parsed: Dictionary = {}
	for arg in OS.get_cmdline_user_args():
		var pair := arg.split("=", true, 1)
		if pair.size() == 2:
			parsed[pair[0]] = pair[1]
	return parsed
