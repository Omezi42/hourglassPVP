class_name SoloBundleThemes
extends RefCounted
## 遠征の束の出どころ(GameDesign.md 27章「山札を育てる」)。束は作戦(`CardCpuDecks` のid)のほかに、
## 第1〜3弾のテーマ(`CardSetLibrary` のid)からも出す。**弾のテーマは束の `theme` に `SET_PREFIX` を付けて区別する**
## (作戦のidとテーマのidが重ならないようにするため)。束の名前・説明・カードはこのクラスが引く。

const SET_PREFIX := "set:"
const NOTE_FORMAT := "%sの束"


static func is_set_theme(theme: String) -> bool:
	return theme.begins_with(SET_PREFIX)


static func set_id_of(theme: String) -> String:
	return theme.trim_prefix(SET_PREFIX)


## 束にできる弾のテーマ(`PackDefinition` に並ぶテーマのうち、レジェンドでないカードを3枚以上持つもの)。
static func set_theme_ids() -> Array[String]:
	var found: Array[String] = []
	for pack_id in PackDefinition.PACK_IDS:
		var pack := PackDefinition.load_pack(pack_id)
		if pack == null:
			continue
		for set_id in pack.set_ids:
			var theme := SET_PREFIX + set_id
			if not found.has(theme) and card_ids_of(theme).size() >= SoloRun.BUNDLE_CARDS:
				found.append(theme)
	return found


## 束の元になるカード。弾のテーマはレジェンドを除く(レジェンドは束で配らず、パックから出すため)。
static func card_ids_of(theme: String) -> Array[String]:
	if not is_set_theme(theme):
		return CardCpuDecks.card_ids_of(theme)
	var found: Array[String] = []
	for id in CardSetLibrary.card_ids(set_id_of(theme)):
		var card := CardLibrary.find_by_id(id)
		if card != null and card.rarity != CardEnums.Rarity.LEGENDARY:
			found.append(id)
	return found


## 束の見出し(「反転の束」「背水の刻の束」)。
static func bundle_name(theme: String) -> String:
	return NOTE_FORMAT % name_of(theme)


static func name_of(theme: String) -> String:
	if is_set_theme(theme):
		return CardSetLibrary.display_name(set_id_of(theme))
	return CardCpuDecks.name_of(theme)


static func summary_of(theme: String) -> String:
	if is_set_theme(theme):
		return CardSetLibrary.description(set_id_of(theme))
	return CardCpuDecks.summary_of(theme)
