class_name KeywordDictScreen
extends SandScreen
## キーワード辞書(GameDesign.md 17章)。空に語の一覧、中央に選んだ語の説明と実演、下の砂にその語を持つ砂時計。
## 遊び方が順に読む画面なのに対し、こちらは語を1つ引きに来る場所。

signal back_pressed
## 砂に立つ1つを押した。図鑑のそのカードへ移る。
signal card_requested(card: CardData)

const TITLE := "キーワード辞書"
const OWNERS := "この能力を持つ砂時計"
const COUNT := "%d種"
const NOBODY := "この能力を持つ砂時計は、まだありません"
const DEMO_SECONDS := 0.3
const PORTRAIT_DUNE := Rect2(28.0, 846.0, 688.0, 434.0)
const FADE_SECONDS := 0.18
const SLIDE := 14.0
## 語の行どうしの間は `Plan.word_step`、大見出しの字の間。
const TRACKING := 0.06
const TITLE_STEP := 4
const TITLE_LEADING := 1.16
## 字の上端から足元の線まで(字の大きさに対する比)。
const TITLE_RISE := 0.88

var _plan := Plan.new()
var _entries := KeywordEntries.all_entries()
var _now := 0
var _back := SandWord.make_back(TITLE)
var _words: Array[SandWord] = []
var _kinds := PaintedShape.new(_paint_kinds)
var _kind_spots: Array[Vector2] = []
var _text := PaintedShape.new(_paint_text)
var _demo := DemoFrame.new()
var _dune := AlmanacDune.new("words")
var _tween: Tween


class Plan:
	extends RefCounted
	var back_at := Vector2(56.0, 60.0)
	var back_px := 34
	## 分類の小見出しと、語が始まる所。語は `word_end` で折り返す。
	var kind_at := Vector2(56.0, 116.0)
	var kind_px := 15
	var word_x := 140.0
	var word_end := 1224.0
	var word_px := 19
	var word_gap := 28.0
	var word_step := 44.0
	var word_reach := Vector2(12.0, 14.0)
	## 大見出しの左上。`title_rows` 行に収まるまで縮める。
	var title_at := Vector2(56.0, 210.0)
	var title_px := 84
	var title_least := 36
	var title_rows := 1
	var title_room := 680.0
	var body_px := 21
	var body_leading := 1.7
	## 見出しの足元の線から、説明の1行目の足元の線まで。
	var body_drop := 56.0
	var body_room := 660.0
	var demo_at := Vector2(772.0, 180.0)
	var demo_wide := 452.0
	## 数が少なければ、`lone` の並べ方で砂時計を大きく立てる。
	var dune := AlmanacDune.Plan.new()
	var lone := AlmanacDune.Plan.new()

	func _init() -> void:
		for plan: AlmanacDune.Plan in [dune, lone]:
			plan.area = Rect2(44.0, 456.0, 1196.0, 264.0)
			plan.columns = 12
		lone.columns = 8
		lone.pitch = 180.0
		lone.tall = 130.0
		lone.name_px = 18
		lone.name_drop = 24.0


static func portrait_plan() -> Plan:
	var plan := Plan.new()
	plan.back_at = Vector2(30.0, 80.0)
	plan.back_px = 44
	plan.kind_at = Vector2(40.0, 162.0)
	plan.kind_px = 20
	plan.word_x = 136.0
	plan.word_end = 700.0
	plan.word_px = 23
	plan.word_gap = 26.0
	plan.word_step = 72.0
	plan.word_reach = Vector2(12.0, 26.0)
	plan.title_at = Vector2(352.0, 424.0)
	plan.title_px = 76
	plan.title_rows = 2
	plan.title_room = 336.0
	plan.body_px = 24
	plan.body_leading = 1.6
	plan.body_drop = 52.0
	plan.body_room = 336.0
	plan.demo_at = Vector2(40.0, 424.0)
	plan.demo_wide = 284.0
	plan.dune = AlmanacDune.upright(PORTRAIT_DUNE)
	plan.lone = AlmanacDune.upright(PORTRAIT_DUNE)
	plan.lone.columns = 4
	plan.lone.pitch = 200.0
	plan.lone.tall = 144.0
	return plan


func _init() -> void:
	super("words")
	visible = false
	_dune.owned = func(_card: CardData) -> bool: return true
	for part: CanvasItem in [_kinds, _text, _demo, _dune, _back]:
		face.add_child(part)
	for i in _entries.size():
		var word := SandWord.make(KeywordEntries.title(_entries[i]), SandWord.On.NIGHT, false)
		word.quiet = true
		word.pressed.connect(show_entry.bind(i))
		_words.append(word)
		face.add_child(word)


func _ready() -> void:
	EscClose.attach(self, back_pressed.emit)
	_back.pressed.connect(back_pressed.emit)
	_dune.picked.connect(card_requested.emit)
	visibility_changed.connect(_on_shown)
	apply_orientation(ScreenOrientation.is_portrait())


## 開くたびに `Main` が呼ぶ。先頭の語から。
func open() -> void:
	_now = 0
	_mark_now()
	_text.repaint()
	_list(false)


func show_entry(index: int) -> void:
	if index == _now:
		return
	_now = index
	_mark_now()
	_text.repaint()
	_list(true)
	_play_demo()
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_text.modulate.a = 0.0
	_text.position.x = SLIDE
	_tween = create_tween().set_parallel()
	_tween.set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	_tween.tween_property(_text, "modulate:a", 1.0, FADE_SECONDS)
	_tween.tween_property(_text, "position:x", 0.0, FADE_SECONDS)


## 実演は、画面が出ているあいだだけ動かす。
func _on_shown() -> void:
	if is_visible_in_tree():
		_play_demo()
	else:
		_demo.stop()


func _play_demo() -> void:
	var demo := KeywordEntries.demo(_entries[_now])
	_demo.visible = not demo.is_empty()
	if demo.is_empty() or not is_visible_in_tree():
		_demo.stop()
		return
	_demo.show_card(demo["card"], int(demo["kind"]), DEMO_SECONDS)


func _mark_now() -> void:
	for i in _words.size():
		_words[i].chosen = i == _now


func _list(moving: bool) -> void:
	var cards := KeywordEntries.cards_with(_entries[_now])
	var note := COUNT % cards.size() if not cards.is_empty() else ""
	var heading := OWNERS if not cards.is_empty() else NOBODY
	cards.sort_custom(CardLibrary.compare_by_cost)
	var section: Dictionary = {"name": heading, "note": note, "cards": cards}
	_dune.arrange(_plan.lone if cards.size() <= _plan.lone.columns else _plan.dune)
	_dune.show_sections([section], moving)


# --- 置く ---------------------------------------------------------------


func _compose() -> void:
	if not is_node_ready():
		return
	_plan = portrait_plan() if portrait else Plan.new()
	_back.place(_plan.back_at, _plan.back_px)
	_place_words()
	_demo.position = _plan.demo_at
	_demo.fit(_plan.demo_wide)
	_mark_now()
	_text.repaint()
	_list(false)
	_play_demo()


## 分類ごとに行を改め、入りきらない語は次の行へ送る。
func _place_words() -> void:
	_kind_spots.clear()
	var at := Vector2(_plan.word_x, _plan.kind_at.y)
	for i in _words.size():
		var fresh: bool = i == 0 or _entries[i]["kind"] != _entries[i - 1]["kind"]
		var wide := SandText.width_of(_words[i].label, _plan.word_px)
		if (fresh and i > 0) or at.x + wide > _plan.word_end:
			at = Vector2(_plan.word_x, at.y + _plan.word_step)
		if fresh:
			_kind_spots.append(Vector2(_plan.kind_at.x, at.y))
		_words[i].place(at, _plan.word_px, HORIZONTAL_ALIGNMENT_LEFT, _plan.word_reach)
		at.x += wide + _plan.word_gap
	_kinds.repaint()


func _paint_kinds(shape: PaintedShape) -> void:
	var soft := SandPalette.today().soft
	for i in _kind_spots.size():
		var name := str(KeywordEntries.CATEGORY_NAMES.values()[i])
		SandText.line(shape, name, _kind_spots[i], _plan.kind_px, soft)


func _paint_text(shape: PaintedShape) -> void:
	var palette := SandPalette.today()
	var entry := _entries[_now]
	var title := KeywordEntries.title(entry)
	var px := _title_px(title)
	# 1行だけの向きでは、字が縮んでも説明の位置を動かさない。
	var at := _plan.title_at
	at.y += (_plan.title_px if _plan.title_rows == 1 else px) * TITLE_RISE
	for row in SandText.paragraph(title, px, _plan.title_room):
		SandText.title(shape, row, at, px, palette.text, px * TRACKING)
		at.y += px * TITLE_LEADING
	at.y += _plan.body_drop - px * TITLE_LEADING
	for row in SandText.paragraph(
		KeywordEntries.description(entry), _plan.body_px, _plan.body_room
	):
		SandText.line(shape, row, at, _plan.body_px, palette.soft)
		at.y += _plan.body_px * _plan.body_leading


## 決めた行の数に収まる、いちばん大きな字。
func _title_px(title: String) -> int:
	var px := _plan.title_px
	while px > _plan.title_least:
		var room := _plan.title_room / (1.0 + TRACKING)
		var rows := SandText.paragraph(title, px, room)
		var broad := 0.0
		for row in rows:
			broad = maxf(broad, SandText.width_of(row, px))
		if rows.size() <= _plan.title_rows and broad <= room and not SandText.cuts_word(rows):
			return px
		px -= TITLE_STEP
	return px
