class_name FoeStanding
extends RefCounted
## 対局の前の場面で名前に添える、段位とデッキの主なテーマの紋章(GameDesign.md 11章「相手が決まってから対局まで」)。
## デッキの中身を明かしすぎないよう、出すのは段位名と、最も多いテーマ(弾)の紋章・名前の1つだけ。

## テーマとして数える最小の枚数(1〜2枚では、そのデッキの方向性とは言えないため)。
const MIN_THEME_CARDS := 3


## 相手のプロフィール(`players/{uid}` のフィールド)から、いまのシーズンの段位。
## 今シーズンまだ遊んでいない人は、全員が戻る最初の段位。
static func tier_of(fields: Dictionary) -> String:
	var tier := str(fields.get("rank_tier", ""))
	if tier.is_empty() or str(fields.get("rank_season", "")) != RankProgress.current_season_key():
		return RankRules.INITIAL_TIER
	return tier


## デッキ(`CardData` の並び)で最も多いテーマの `set_id`。基本セットは誰のデッキにもあるため数えない。
## `MIN_THEME_CARDS` 枚に満たなければ空。同数なら `CardSetLibrary.ORDERED_IDS` の早いほう。
static func dominant_set(deck: Array) -> String:
	var counts := {}
	for card: CardData in deck:
		if not card.set_id.is_empty():
			counts[card.set_id] = int(counts.get(card.set_id, 0)) + 1
	var best := ""
	var best_count := MIN_THEME_CARDS - 1
	var order: Array[String] = CardSetLibrary.ORDERED_IDS.duplicate()
	for set_id in counts:
		if not order.has(set_id):
			order.append(set_id)
	for set_id in order:
		if int(counts.get(set_id, 0)) > best_count:
			best = set_id
			best_count = int(counts[set_id])
	return best


## テーマの紋章。テーマの先頭のカードのもの(テーマ専用の紋章は持たないため)。無ければ null。
static func emblem_of(set_id: String) -> Texture2D:
	if set_id.is_empty():
		return null
	var ids := CardSetLibrary.card_ids(set_id)
	if ids.is_empty():
		return null
	var card := CardLibrary.find_by_id(ids[0])
	return card.emblem if card != null else null


## 段位名。プラチナはレートを添える。
static func standing_text(tier: String, rating: int) -> String:
	if tier == RankRules.PLATINUM_KEY:
		return "%s レート %d" % [RankRules.display_name(tier), rating]
	return RankRules.display_name(tier)


## `{"tier": 段位名, "emblem": Texture2D, "theme": テーマ名}`。テーマが無ければ紋章・テーマ名は空。
static func note(fields: Dictionary, deck: Array) -> Dictionary:
	var made := theme_of(deck)
	made["tier"] = standing_text(tier_of(fields), int(fields.get("rank_rating", 0)))
	return made


static func theme_of(deck: Array) -> Dictionary:
	var set_id := dominant_set(deck)
	return {
		"emblem": emblem_of(set_id),
		"theme": CardSetLibrary.display_name(set_id) if not set_id.is_empty() else "",
	}
