class_name CreditsWindow
extends SandWindow
## 使っている素材の作者を並べる窓(GameDesign.md 9章)。メニューから開く。出所の記録は `assets/CREDITS.md`。

const WIDE := 620.0
const TITLE := "クレジット"
const FULL_TEXT := "ライセンスの全文"
const CAPTION := 92.0
## 見出しと、右に並ぶ物の1行目をそろえる行の高さ。
const LINE := 30.0
const ENTRY_GAP := 9.0
## 見出しと、[名前, 添え書き] の並び。
const GROUPS := [
	[
		"音楽",
		[
			["展覧会の絵より「キエフの大門」", "ムソルグスキー作曲"],
			["平均律クラヴィーア曲集 第1巻より 前奏曲 第1番", "J.S.バッハ作曲、Kimiko Ishizaka 演奏"],
			["ゴルトベルク変奏曲より「アリア」", "J.S.バッハ作曲、Kimiko Ishizaka 演奏"],
		]
	],
	["効果音", [["Vrymaa、Kinoton、qubodup、kyles、ahill86、Kenney", ""]]],
	["アイコン", [["icooon-mono", ""]]],
	["書体", [["Zen Kaku Gothic New、Zen Old Mincho", ""]]],
	["エンジン", [["Godot Engine", ""]]],
]

var _license := LicenseWindow.new()


func _init() -> void:
	super()
	title = TITLE
	wide = WIDE


func _ready() -> void:
	super()
	add_child(_license)


func open() -> void:
	rise()


func _fill() -> void:
	for group: Array in GROUPS:
		_add_group(group[0], group[1])
	set_side(FULL_TEXT, _license.open)


func _add_group(caption: String, entries: Array) -> void:
	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation", px(ENTRY_GAP))
	for entry: Array in entries:
		stack.add_child(_entry(entry[0], entry[1]))
	var word := SandNote.new(caption, px(CAPTION_PX), SandPalette.today().soft, px(CAPTION))
	word.line_box = px(LINE)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 0)
	for part: Control in [word, stack]:
		part.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		row.add_child(part)
	body.add_child(row)


func _entry(heading: String, note: String) -> VBoxContainer:
	var palette := SandPalette.today()
	var broad := room() - px(CAPTION)
	var made := VBoxContainer.new()
	made.add_theme_constant_override("separation", 0)
	var first := SandNote.new(heading, px(UiPalette.T_BODY), palette.text, broad)
	if first.rows() == 1:
		first.line_box = px(LINE)
	made.add_child(first)
	if not note.is_empty():
		made.add_child(SandNote.new(note, px(UiPalette.T_SMALL), palette.soft, broad))
	return made
