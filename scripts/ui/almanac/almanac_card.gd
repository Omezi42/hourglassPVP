class_name AlmanacCard
extends Control
## 選んだ1枚の解説(GameDesign.md 9章「砂時計図鑑」)。名前・種類・数字・効果の文・フレーバーテキストを空へ直に書く。
## 効果の文は札と同じ書き方(`CardWords`)で、「いつ」や語は押すと意味を引ける。

signal word_pressed(entry: Dictionary)

const SPELL := "砂術"
const GLASS := "砂時計"
const PLAIN := "能力を持たない砂時計。"
const FACTS: Array[String] = ["コスト", "攻撃力", "体力"]
const LINE_PITCH := 1.42
const HEAD_PITCH := 1.62
const HEAD_SCALE := 0.88
const BLOCK_GAP := 0.5
## 押せる語は下に線を引くので、次の行とのあいだを足す。
const LINK_GAP := 0.32
const NAME_TRACKING := 1.0
const FACT_PITCH := 1.12
const FADE_SECONDS := 0.18
const REACH := Vector2(10.0, 14.0)
const PORTRAIT_REACH := Vector2(12.0, 26.0)


## 向きごとの置き方。字の場所は足元の線の上の点。
class Look:
	extends RefCounted
	var name_at: Vector2
	var name_px: int
	var name_room: float
	var kind_y: float
	var kind_px: int
	var fact_y: float
	var fact_px: int
	var value_px: int
	var fact_gap: float
	## 効果の文の範囲。文の多いカードは、`text_px` から `text_min` まで字を縮めて収める。
	var text: Rect2
	var text_px: int
	var text_min: int
	var flavor_at: Vector2
	var flavor_px: int

	static func landscape() -> Look:
		var look := Look.new()
		look.name_at = Vector2(356.0, 148.0)
		look.name_px = 36
		look.name_room = 224.0
		look.kind_y = 174.0
		look.kind_px = 15
		look.fact_y = 206.0
		look.fact_px = 13
		look.value_px = 28
		look.fact_gap = 62.0
		look.text = Rect2(357.0, 252.0, 186.0, 182.0)
		look.text_px = 16
		look.text_min = 13
		look.flavor_at = Vector2(56.0, 455.0)
		look.flavor_px = 15
		return look

	static func portrait() -> Look:
		var look := Look.new()
		look.name_at = Vector2(392.0, 178.0)
		look.name_px = 50
		look.name_room = 304.0
		look.kind_y = 214.0
		look.kind_px = 22
		look.fact_y = 256.0
		look.fact_px = 20
		look.value_px = 40
		look.fact_gap = 98.0
		look.text = Rect2(393.0, 312.0, 300.0, 238.0)
		look.text_px = 24
		look.text_min = 20
		look.flavor_at = Vector2(32.0, 584.0)
		look.flavor_px = 22
		return look


var card: CardData
## 文がいちばん下まで使った高さ(検査用)。
var text_bottom := 0.0
var _look := Look.landscape()
var _portrait := false
var _lines: Array[Dictionary] = []
var _words: Array[SandWord] = []
var _fade: Tween


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func arrange(portrait: bool) -> void:
	_portrait = portrait
	_look = Look.portrait() if portrait else Look.landscape()
	if card != null:
		_write()


func show_card(p_card: CardData, moving := true) -> void:
	card = p_card
	_write()
	if _fade != null and _fade.is_valid():
		_fade.kill()
	modulate.a = 0.0 if moving else 1.0
	if moving:
		_fade = create_tween()
		_fade.tween_property(self, "modulate:a", 1.0, FADE_SECONDS)


## いまの字の大きさ(検査用)。
func text_px() -> int:
	return 0 if _lines.is_empty() else int(_lines[-1]["px"])


## 効果の文を組む。収まるまで字を1つずつ縮める。
func _write() -> void:
	for word in _words:
		word.queue_free()
	_words.clear()
	var blocks := CardWords.paragraphs(card)
	if blocks.is_empty():
		blocks = [["", PLAIN]]
	var px := roundi(_look.text_px * TextSize.factor())
	while true:
		_lines = _wrap(blocks, px)
		if text_bottom <= _look.text.end.y or px <= _look.text_min:
			break
		px -= 1
	for line in _lines:
		if line["entry"].is_empty():
			continue
		var word := SandWord.make(line["text"], SandWord.On.NIGHT)
		var reach := PORTRAIT_REACH if _portrait else REACH
		word.place(line["at"], line["px"], HORIZONTAL_ALIGNMENT_LEFT, reach)
		word.pressed.connect(func() -> void: word_pressed.emit(line["entry"]))
		add_child(word)
		_words.append(word)
	queue_redraw()


## `{"text", "at", "px", "entry", "head"}` の並び。`entry` は引ける語の辞書の項目(引けなければ空)。
func _wrap(blocks: Array, px: int) -> Array[Dictionary]:
	var made: Array[Dictionary] = []
	var at := _look.text.position
	var head_px := maxi(roundi(px * HEAD_SCALE), _look.text_min)
	for block: Array in blocks:
		var head: String = block[0]
		if not head.is_empty():
			at.y += head_px * HEAD_PITCH
			var entry := KeywordEntries.entry_of_words(head)
			made.append({"text": head, "at": at, "px": head_px, "entry": entry, "head": true})
			at.y += head_px * LINK_GAP if not entry.is_empty() else 0.0
		for row in CardFaceType.wrap(str(block[1]), _look.text.size.x / px):
			at.y += px * LINE_PITCH
			made.append({"text": row, "at": at, "px": px, "entry": {}, "head": false})
		text_bottom = at.y
		at.y += px * BLOCK_GAP
	return made


func _draw() -> void:
	if card == null:
		return
	var palette := SandPalette.today()
	_draw_name(palette)
	var at := Vector2(_look.name_at.x, _look.kind_y)
	SandText.line(self, SPELL if card.is_spell else GLASS, at, _look.kind_px, palette.soft)
	var values := [card.cost, card.initial_attack, card.initial_health()]
	var inks := [SandPalette.cost_ink, SandPalette.attack_ink, SandPalette.health_ink]
	# 砂術は盤面へ出ないので、攻撃力も体力も無い。
	for i in 1 if card.is_spell else FACTS.size():
		at = Vector2(_look.name_at.x + _look.fact_gap * i, _look.fact_y)
		SandText.line(self, FACTS[i], at, _look.fact_px, palette.soft)
		at.y += _look.value_px * FACT_PITCH
		SandText.line(self, str(values[i]), at, _look.value_px, inks[i])
	for line in _lines:
		if line["entry"].is_empty():
			var ink: Color = palette.soft if line["head"] else palette.text
			SandText.line(self, line["text"], line["at"], line["px"], ink)
	if not card.flavor_text.is_empty():
		SandText.line(self, card.flavor_text, _look.flavor_at, _look.flavor_px, palette.soft)


func _draw_name(palette: SandPalette) -> void:
	var px := _look.name_px
	while SandText.title_width(card.display_name, px, NAME_TRACKING) > _look.name_room:
		px -= 1
	SandText.title(self, card.display_name, _look.name_at, px, palette.text, NAME_TRACKING)
