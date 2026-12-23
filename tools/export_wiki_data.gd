extends SceneTree
## 攻略サイトが読むJSONを、ゲームのデータから書き出す(Architecture.md 10.21節)。`build_wiki.py` が呼ぶ。
##
##   godot --headless --path . --script res://tools/export_wiki_data.gd -- --out=(フォルダ)
##       [--tome=2026-12-24:89,...]
##
## `--tome` は「日付:問題集の番号」。渡した日の今日の1問だけを `tome/{日付}.json` へ書く。
## `--tome` だけを調べ直したいときは `--only-tome` を付ける。

const PuzzleSolver := preload("res://tools/shorts/puzzle_solver.gd")
const FirstMoves := preload("res://tools/shorts/first_moves.gd")
const PACK_DIR := "res://data/packs"
## 地層にまとめるときの、刻ではないセットの呼び名(GameDesign.md 32章「図鑑」)。
const LOOSE_NAME := "テーマ外"
const LOOSE_ERA := {"name": "刻の外", "about": "どの刻にも属さない"}
const GIFT_ERA := {"id": "gift", "name": "贈りもの", "wave": "", "about": "ソロモードとプレゼントで手に入る"}
const BASE_ERA := {"id": "", "name": "基本セット", "wave": "", "about": "全員が最初から持っている%d枚"}
const BASE_ART := "sand"
const PALETTE_KEYS: Array[String] = [
	"sky_top",
	"sky_low",
	"haze",
	"disc_color",
	"far_lit",
	"far_shade",
	"mid_lit",
	"mid_shade",
	"sand_hi",
	"sand_mid",
	"sand_low",
	"ink",
	"ink_soft",
	"plate_top",
	"plate_hi",
	"plate_low",
	"text",
	"soft",
	"accent",
]
const COLD_KEYS: Array[String] = ["cold_hi", "cold_mid", "cold_low"]

var _out := ""
var _cards: Array[CardData] = []
## セットのid → 弾の名前。
var _waves := {}


func _initialize() -> void:
	var days: PackedStringArray = []
	var only_tome := false
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):
			_out = arg.trim_prefix("--out=")
		elif arg.begins_with("--tome="):
			days = arg.trim_prefix("--tome=").split(",", false)
		elif arg == "--only-tome":
			only_tome = true
	_cards = CardLibrary.sorted_by_pool_index()
	for name in DirAccess.get_files_at(PACK_DIR):
		var pack := load(PACK_DIR.path_join(name)) as PackDefinition
		for set_id in pack.set_ids:
			_waves[set_id] = pack.display_name
	if not only_tome:
		_write("eras.json", _eras())
		_write("cards.json", {"cards": _cards.map(_card)})
		_write("palettes.json", _palettes())
		for card in _cards:
			var form := HourglassForms.form(card.id)
			if form != null:
				_write("forms/%s.json" % card.id, _form(form))
	var book := FirstMoves.book()
	for day in days:
		var parts := day.split(":")
		_write("tome/%s.json" % parts[0], _tome(book[int(parts[1]) - 1], int(parts[1])))
	print("wiki data: %d cards, %d days" % [_cards.size(), days.size()])
	quit()


func _write(path: String, data: Variant) -> void:
	var full := _out.path_join(path)
	DirAccess.make_dir_recursive_absolute(full.get_base_dir())
	var file := FileAccess.open(full, FileAccess.WRITE)
	file.store_string(JSON.stringify(data))
	file.close()


# --- カードと刻 -----------------------------------------------------------


func _card(card: CardData) -> Dictionary:
	var sand := HourglassForms.sand_color(card.id)
	return {
		"id": card.id,
		"display_name": card.display_name,
		"cost": card.cost,
		"total_sand": card.total_sand,
		"initial_attack": card.initial_attack,
		"is_spell": card.is_spell,
		"cannot_attack": card.cannot_attack,
		"quick": CardEnums.Keyword.QUICK in card.keywords,
		"pool_index": card.pool_index,
		"describe": card.describe(),
		"flavor": card.flavor_text,
		"era": _era_of(card),
		"rarity": card.rarity,
		"sand": [snappedf(sand.r, 0.001), snappedf(sand.g, 0.001), snappedf(sand.b, 0.001)],
		"kind": HourglassForms.sand_kind(card.id),
	}


## パックに入っているセットはそのまま、入っていないセットは「贈りもの」、セットの無いカードは基本セット。
func _era_of(card: CardData) -> String:
	if card.set_id.is_empty():
		return BASE_ERA["id"]
	return card.set_id if _waves.has(card.set_id) else GIFT_ERA["id"]


## 図鑑の地層。新しい刻ほど上、「刻の外」はその弾のいちばん下、底は「贈りもの」と基本セット。
func _eras() -> Array:
	var groups := {}
	for set_id in CardSetLibrary.ORDERED_IDS:
		if _waves.has(set_id):
			groups.get_or_add(_waves[set_id], []).append(set_id)
	var order: Array = groups.keys()
	order.reverse()
	var eras := []
	for wave: String in order:
		var loose := []
		var sets: Array = groups[wave]
		sets.reverse()
		for set_id: String in sets:
			var era := {"id": set_id, "name": CardSetLibrary.display_name(set_id), "wave": wave}
			era["about"] = _about(set_id)
			if era["name"] == LOOSE_NAME:
				loose.append(era.merged(LOOSE_ERA, true))
			else:
				eras.append(era)
		eras.append_array(loose)
	var base := BASE_ERA.duplicate()
	base["about"] = base["about"] % _in_era(base["id"]).size()
	eras.append_array([GIFT_ERA.duplicate(), base])
	for era: Dictionary in eras:
		era["art"] = _face_of(era["id"])
	return eras.filter(func(era: Dictionary) -> bool: return not _in_era(era["id"]).is_empty())


## 説明の末尾の「の9枚」「5枚」は、並んでいるカードを見れば分かるため外す。
func _about(set_id: String) -> String:
	var tail := RegEx.create_from_string("の?\\d+枚$")
	return tail.sub(CardSetLibrary.description(set_id), "")


func _in_era(era_id: String) -> Array:
	return _cards.filter(func(card: CardData) -> bool: return _era_of(card) == era_id)


## 地層の色に使うカード。その刻でいちばん珍しいもの(同じならコストの高いもの)。
func _face_of(era_id: String) -> String:
	if era_id == BASE_ERA["id"]:
		return BASE_ART
	var best: CardData = null
	for card: CardData in _in_era(era_id):
		if best == null or [card.rarity, card.cost] > [best.rarity, best.cost]:
			best = card
	return best.id if best != null else BASE_ART


# --- 色と形 ---------------------------------------------------------------


func _palettes() -> Dictionary:
	var by_card := {}
	for card in _cards:
		by_card[card.id] = _palette(SandPalette.of(HourglassForms.sand_color(card.id)))
	var fixed := {
		"cost": _hex(SandPalette.cost),
		"attack": _hex(SandPalette.attack),
		"health": _hex(SandPalette.health),
		"select": _hex(SandPalette.select),
		"foe": _hex(SandPalette.foe),
		"good": _hex(SandPalette.good),
	}
	var sky := HourglassVessel.SKY_TONE
	var deep := HourglassVessel.DEEP_TONE
	return {
		"cards": by_card,
		"fixed": fixed,
		"sky": _hex(SandPalette.lch(sky.x, sky.y, sky.z)),
		"deep": _hex(SandPalette.lch(deep.x, deep.y, deep.z)),
	}


func _palette(made: SandPalette) -> Dictionary:
	var colors := {}
	for key in PALETTE_KEYS:
		colors[key] = _hex(made.get(key))
	for i in COLD_KEYS.size():
		colors[COLD_KEYS[i]] = _hex(made.cold[i])
	return colors


func _hex(color: Color) -> String:
	return "#" + color.to_html(false)


func _form(form: HourglassFormData) -> Dictionary:
	var made := {"mark": form.svg("mark")}
	if form.is_vessel():
		made["back"] = form.svg("back")
		made["front"] = form.svg("front")
		made["widths"] = Array(form.glass_widths)
		made["neck"] = [form.neck.x, form.neck.y]
		made["room"] = form.room_height
		made["levels"] = Marshalls.raw_to_base64(form.levels)
	return made


# --- 今日の1問 -------------------------------------------------------------


## 盤面と3つの手、それぞれを指した直後の盤面。サイトはルールを計算せず、これを出すだけにする。
func _tome(entry: Dictionary, number: int) -> Dictionary:
	var state := PuzzleSolver.build(PuzzleStageData.from_dict(entry["stage"], "wiki"))
	var made := FirstMoves.choices(state, entry["solution"][0], number)
	var moves := []
	for choice: Dictionary in made["choices"]:
		var after := PuzzleSolver.step(state, choice["action"])
		moves.append({"text": _sentence(choice), "left": choice["left"], "after": _board(after)})
		after.free()
	var data := _board(state)
	data["mana"] = state.mana[0]
	data["flip_rights"] = state.flip_right_remaining.get(0, 0)
	data["hand"] = state.hand[0].map(func(card: CardData) -> String: return card.id)
	data["notes"] = FirstMoves.notable_cards(state)
	data["moves"] = moves
	data["answer"] = made["answer"]
	data["first"] = int(entry["metrics"]["first"])
	data["good_first"] = int(entry["metrics"]["good_first"])
	data["steps"] = entry["solution"].size()
	state.free()
	return data


func _board(state: MatchState) -> Dictionary:
	return {
		"own": state.board[0].map(_unit), "foe": state.board[1].map(_unit), "foe_hp": state.hp[1]
	}


func _unit(unit: CardInstance) -> Variant:
	if unit == null:
		return null
	return {
		"id": unit.data.id, "h": unit.health, "a": unit.attack, "guard": FirstMoves.is_guard(unit)
	}


## 手の文。「誰が・何を」を省かない(盤面を読み慣れていない人が読むため)。
func _sentence(move: Dictionary) -> String:
	var action: Dictionary = move["action"]
	var name: String = move["name"]
	match action["type"]:
		"play":
			return (
				"%sを出す" % name if move["aim"].is_empty() else "%sを出し、効果を%sに使う" % [name, move["aim"]]
			)
		"cast":
			return "%sを使う" % name if move["aim"].is_empty() else "%sを%sに使う" % [name, move["aim"]]
		"attack":
			return (
				"%sで相手のHPを攻撃する" % name
				if move["aim"].is_empty()
				else "%sで%sを攻撃する" % [name, move["aim"]]
			)
		"flip_right":
			var whose := "相手の" if int(action["target_side"]) == 1 else ""
			return "反転権で%s%sを反転させる" % [whose, name]
	return "%sを反転させる" % name
