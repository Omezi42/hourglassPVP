extends "res://tools/export_share_art.gd"
## カードの詳細の絵の部品(器の絵と、札に書くこと)を書き出す(Architecture.md 10.14節)。`build_card_art.py` が呼ぶ。
## 器の砂は、隣に書く攻撃力と体力の数字どおりにする。
##
## 実行: godot --path . --script tools/export_card_parts.gd -- --out=(フォルダ) [--only=(id),(id)…]

const CARD_SIZE := Vector2i(440, 560)
const CARD_MARK_SCALE := 0.8

var _table := {}


func _cards() -> Array[CardData]:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--only="):
			var wanted := arg.trim_prefix("--only=").split(",")
			return super().filter(func(card: CardData) -> bool: return card.id in wanted)
	return super()


func _size() -> Vector2i:
	return CARD_SIZE


func _mark_scale() -> float:
	return CARD_MARK_SCALE


func _fallen(card: CardData) -> int:
	return card.initial_attack


func _note(card: CardData) -> void:
	_table[card.id] = {
		"name": card.display_name,
		"cost": card.cost,
		"is_spell": card.is_spell,
		"attack": card.initial_attack,
		"health": card.initial_health(),
		"flavor": card.flavor_text,
		"text": CardWords.paragraphs(card),
		"palette": PaletteTable.of_card(card.id),
	}


func _write_table() -> void:
	var colors := {
		"attack": PaletteTable.hex(SandPalette.attack),
		"health": PaletteTable.hex(SandPalette.health),
	}
	_write_json("cards.json", {"colors": colors, "cards": _table})
