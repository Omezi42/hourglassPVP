class_name CardDeckFilter
extends SandWindow
## カードを絞り込む窓(GameDesign.md 9章「デッキ編集」)。名前・種類・コスト・キーワード・テーマを重ねて絞る。
##
## 条件をここで合わせ、画面側は `changed` を受けて並べ直すだけにする。コストとテーマの選択肢は、
## いまあるカードと弾から作るため、カードが増えてもここへ書き足す作業は無い。

signal changed

## テーマの選択値。空は指定なし、`THEME_BASE` は基本セット、それ以外は `CardSetLibrary` のid。
const THEME_BASE := "base"
const THEME_BASE_LABEL := "基本"
const KINDS := ["すべて", "砂時計", "砂術"]
const KIND_ALL := 0
const KIND_UNIT := 1
const KIND_SPELL := 2
const ALL := "すべて"
const TITLE := "カードを絞り込む"
const SHOW := "%d種を見る"
const NONE := "合うカードがありません"
const RESET := "すべて外す"
const NAME_HINT := "名前で探す"
const WIDE := 1090.0
const COLUMN_GAP := 44.0
const CAPTION := 96.0
const PACK := 64.0
const SEARCH := Vector2(270.0, 40.0)

## 0 は「すべて」。それ以外はそのコストだけを通す。
var _cost := 0
## -1 は指定なし。それ以外は `CardEnums.Keyword` の値。
var _keyword := -1
## カードの種類。0=すべて / 1=砂時計だけ / 2=砂術だけ(GameDesign.md 6章)。
var _kind := KIND_ALL
var _theme := ""
var _query := ""
## テーマの並び(弾ごと)と、その中のid。
var _theme_rows: Array[SandChoice] = []
var _theme_ids: Array = []
var _column: VBoxContainer


func _init() -> void:
	super()
	title = TITLE
	wide = WIDE


func open() -> void:
	rise()


func matches(card: CardData) -> bool:
	if _cost > 0 and card.cost != _cost:
		return false
	if _kind == KIND_UNIT and card.is_spell:
		return false
	if _kind == KIND_SPELL and not card.is_spell:
		return false
	if _keyword >= 0 and not card.keywords.has(_keyword):
		return false
	var name_ok := _query.is_empty() or card.display_name.containsn(_query)
	return name_ok and theme_matches(card, _theme)


## `theme` は空(指定なし)・`THEME_BASE`・`CardSetLibrary` のid。
static func theme_matches(card: CardData, theme: String) -> bool:
	if theme.is_empty():
		return true
	if theme == THEME_BASE:
		return card.set_id.is_empty()
	return card.set_id == theme


## 絞り込みに並べるテーマ。弾ごとに `{"pack": 弾の名前, "sets": [テーマのid]}`(GameDesign.md 9章)。
## 弾を足すとここへ自動で並ぶ。
static func theme_groups() -> Array[Dictionary]:
	var groups: Array[Dictionary] = []
	for pack_id in ShopCatalog.pack_ids():
		var pack := PackDefinition.load_pack(pack_id)
		var sets: Array[String] = []
		for set_id in pack.set_ids:
			if not CardSetLibrary.card_ids(set_id).is_empty():
				sets.append(set_id)
		groups.append({"pack": pack.display_name, "sets": sets})
	return groups


## 現在適用されている絞り込み条件の数。ボタンのバッジ表示に使う。
func active_filter_count() -> int:
	var count := 0
	if _cost > 0:
		count += 1
	if _keyword >= 0:
		count += 1
	if _kind > 0:
		count += 1
	if not _theme.is_empty():
		count += 1
	if not _query.is_empty():
		count += 1
	return count


func reset_filters() -> void:
	_cost = 0
	_keyword = -1
	_kind = KIND_ALL
	_theme = ""
	_query = ""
	if visible:
		refill()
	changed.emit()


func _fill() -> void:
	_theme_rows.clear()
	_theme_ids.clear()
	var columns: Array[VBoxContainer] = []
	var holder := HBoxContainer.new()
	holder.add_theme_constant_override("separation", px(COLUMN_GAP))
	for i in 1 if portrait else 2:
		var column := VBoxContainer.new()
		column.add_theme_constant_override("separation", px(LINE_GAP))
		column.custom_minimum_size.x = _column_room()
		holder.add_child(column)
		columns.append(column)
	body.add_child(holder)
	_column = columns.front()
	_add_name()
	_add("種類", _words(KINDS, _kind, CAPTION, _on_kind))
	var costs := CostPicks.new(_pool_costs(), _cost, unit)
	costs.picked.connect(func(cost: int) -> void: _set_and_tell(&"_cost", cost))
	_add("コスト", costs)
	_add_keywords()
	_column = columns.back()
	_add_themes()
	set_side(RESET, reset_filters)
	set_go("", close)
	_count()


func _column_room() -> float:
	return room() if portrait else (room() - px(COLUMN_GAP)) * 0.5


func _add(caption: String, made: Control, broad := CAPTION) -> void:
	pair(caption, broad, made, _column)


func _words(labels: Array, now: int, broad: float, on_picked: Callable) -> SandChoice:
	var made := SandChoice.new(labels, now, px(UiPalette.T_BODY), _column_room() - px(broad), unit)
	made.picked.connect(on_picked)
	return made


func _add_name() -> void:
	var edit := LineEdit.new()
	edit.text = _query
	edit.placeholder_text = NAME_HINT
	edit.custom_minimum_size = SEARCH * unit
	SandField.dress(edit, px(UiPalette.T_BODY))
	edit.text_changed.connect(
		func(text: String) -> void: _set_and_tell(&"_query", text.strip_edges())
	)
	edit.text_submitted.connect(func(_text: String) -> void: edit.release_focus())
	MobileTextInput.wire(edit, NAME_HINT)
	_add("名前", edit)


func _add_keywords() -> void:
	var labels: Array = [ALL]
	for keyword in CardEnums.NAMED:
		labels.append(CardEnums.keyword_name(keyword))
	var now := CardEnums.NAMED.find(_keyword) + 1
	_add("キーワード", _words(labels, now, CAPTION, _on_keyword))


func _add_themes() -> void:
	_add_theme_row("テーマ", ["", THEME_BASE], [ALL, THEME_BASE_LABEL])
	for group in theme_groups():
		var names: Array = []
		for set_id: String in group["sets"]:
			names.append(CardSetLibrary.display_name(set_id))
		_add_theme_row(str(group["pack"]), group["sets"], names)


func _add_theme_row(caption: String, ids: Array, names: Array) -> void:
	var at := _theme_rows.size()
	var row := _words(names, ids.find(_theme), PACK, _on_theme.bind(at))
	_theme_rows.append(row)
	_theme_ids.append(ids)
	_add(caption, row, PACK)


func _on_kind(index: int) -> void:
	_set_and_tell(&"_kind", index)


func _on_keyword(index: int) -> void:
	_set_and_tell(&"_keyword", -1 if index == 0 else int(CardEnums.NAMED[index - 1]))


func _on_theme(index: int, at: int) -> void:
	for i in _theme_rows.size():
		if i != at:
			_theme_rows[i].chosen = -1
	_set_and_tell(&"_theme", str(_theme_ids[at][index]))


func _set_and_tell(what: StringName, value: Variant) -> void:
	set(what, value)
	_count()
	changed.emit()


## 残る種類の数を、押す1手に出す。
func _count() -> void:
	var left := CardLibrary.all_cards().filter(matches).size()
	_go.title = SHOW % left if left > 0 else NONE
	_place_foot(_scroll.position.y + _scroll.size.y + px(FOOT) + px(FOOT_GAP))


## プールに実在するコストだけを昇順で返す。
func _pool_costs() -> Array[int]:
	var costs: Array[int] = []
	for card in CardLibrary.all_cards():
		if not costs.has(card.cost):
			costs.append(card.cost)
	costs.sort()
	return costs
