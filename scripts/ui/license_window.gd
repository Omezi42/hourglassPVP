class_name LicenseWindow
extends SandWindow
## ライセンスの全文を読む窓(GameDesign.md 9章)。`CreditsWindow` から開く。
## Godot と部品の文は Godot 自身が持つものを出す(版を上げても古くならない)。

enum Tab { ENGINE, PARTS, FONTS }

const WIDE := 760.0
const TITLE := "ライセンス"
const TABS := ["Godot Engine", "Godotの部品", "書体"]
## 書体の名前 → 同梱のライセンス。1行目が著作権の表示で、残りはどれも同じ文。
const FONTS := {
	"Zen Kaku Gothic New": "res://assets/fonts/LICENSE_ZenKakuGothicNew.txt",
	"Zen Old Mincho": "res://assets/fonts/LICENSE_ZenOldMincho.txt",
}
const COPYRIGHT := "Copyright"
## 段落の上に空ける長さ(まとまりの見出し / 見出しのすぐ下 / ほかの段落)。
const HEAD_GAP := 26.0
const FIRST_GAP := 3.0
const BLOCK_GAP := 11.0
## 本文と送りの棒の間。
const BAR_GAP := 18.0
## 元の文はどれも70字前後で折ってある。これより短い行は、書いた人がそこで改行している。
const SHORT_LINE := 50
## 箇条書きの頭(「(a) 」「1. 」「b. 」「* 」)。
const ITEM := "^(\\([0-9a-z]{1,3}\\)|[0-9]{1,2}\\.|[a-z]\\.|[*-])\\s"
## 見えている高さの何倍先まで作っておくか・1コマで作る段落の数。
## 部品の全文は550段落を超え、一度に作ると開くときに固まるため、読み進めたぶんだけ作る。
const AHEAD := 2.0
const BATCH := 10

var _tab := Tab.ENGINE
var _reader: ScrollContainer
var _page: VBoxContainer
## これから出す段落([文, 見出しか])。
var _waiting: Array[Array] = []
var _after_heading := false
var _item := RegEx.create_from_string(ITEM)


func _init() -> void:
	super()
	title = TITLE
	wide = WIDE


func open() -> void:
	_tab = Tab.ENGINE
	rise()


func _process(_delta: float) -> void:
	if _waiting.is_empty() or not is_visible_in_tree():
		return
	if _page.size.y - _reader.scroll_vertical < _reader.size.y * (1.0 + AHEAD):
		_show_more()


func _fill() -> void:
	body.add_child(words(TABS, _tab, 0.0, _on_tab))
	_reader = ScrollContainer.new()
	_reader.custom_minimum_size = Vector2(room(), spare() - SandChoice.row() - px(ROW_GAP))
	_reader.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	TouchScroll.enable(_reader)
	SandScroll.dress(_reader, unit, true)
	_page = VBoxContainer.new()
	_page.add_theme_constant_override("separation", 0)
	_reader.add_child(_page)
	body.add_child(_reader)
	_waiting.clear()
	match _tab:
		Tab.ENGINE:
			_queue_text(Engine.get_license_text())
		Tab.PARTS:
			_queue_parts()
		Tab.FONTS:
			_queue_fonts()
	_show_more()


func _on_tab(index: int) -> void:
	_tab = index as Tab
	refill()


func _queue_parts() -> void:
	for part: Dictionary in Engine.get_copyright_info():
		_waiting.append([part["name"], true])
		for piece: Dictionary in part["parts"]:
			var owners := PackedStringArray()
			for owner_name: String in piece["copyright"]:
				owners.append("%s (c) %s" % [COPYRIGHT, owner_name])
			owners.append("License: %s" % piece["license"])
			_waiting.append(["\n".join(owners), false])
	var licenses := Engine.get_license_info()
	for license: String in licenses:
		_waiting.append([license, true])
		_queue_text(licenses[license])


func _queue_fonts() -> void:
	var terms := ""
	for font: String in FONTS:
		var parts := FileAccess.get_file_as_string(FONTS[font]).split("\n", true, 1)
		_waiting.append([font, true])
		_waiting.append([parts[0].strip_edges(), false])
		if terms.is_empty():
			terms = parts[1]
	_queue_text(terms)


func _queue_text(text: String) -> void:
	for block in text.replace("\r", "").split("\n\n", false):
		var flowed := _flow(block)
		if not flowed.is_empty():
			_waiting.append([flowed, false])


## 折ってある行を、幅に合わせて折り直せるようにつなぐ。書いた人が改行した所は残し、罫線の行は落とす。
func _flow(block: String) -> String:
	var made := ""
	var ended := false
	for raw in block.split("\n", false):
		var line := " ".join(raw.split(" ", false))
		if line.lstrip("-=").is_empty():
			ended = true
			continue
		if not made.is_empty():
			var apart := ended or line.begins_with(COPYRIGHT) or _item.search(line) != null
			made += "\n" if apart else " "
		made += line
		ended = line.length() < SHORT_LINE
	return made


func _show_more() -> void:
	for i in mini(BATCH, _waiting.size()):
		var next: Array = _waiting.pop_front()
		_add(next[0], next[1])


func _add(text: String, heading: bool) -> void:
	var palette := SandPalette.today()
	var gap := HEAD_GAP if heading else (FIRST_GAP if _after_heading else BLOCK_GAP)
	var space := StyleBoxEmpty.new()
	space.content_margin_top = px(gap) if _page.get_child_count() > 0 else 0
	var broad := room() - px(BAR_GAP)
	var label := Label.new()
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size.x = broad
	label.size.x = broad
	label.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	label.add_theme_stylebox_override("normal", space)
	label.add_theme_font_size_override(
		"font_size", px(UiPalette.T_BODY if heading else UiPalette.T_SMALL)
	)
	label.add_theme_color_override("font_color", palette.text if heading else palette.soft)
	label.add_theme_constant_override("outline_size", 0)
	label.add_theme_color_override("font_shadow_color", Color.TRANSPARENT)
	label.text = text
	_page.add_child(label)
	_after_heading = heading
