class_name CardDeckSheet
extends Control
## 共有用のデッキ表(GameDesign.md 9章)。デッキの中身を1枚の絵として書き出すための組み立て。
##
## 画面へ直接置かず、`SubViewport` の中だけで生きる。書き出す画像と、共有の窓へ映しているものが同じ実体になり、
## 見本と書き出しが食い違う経路が無い。中身は「30枚を見る」と同じ札の並び(`CardSpread`)で、画面で見た形と
## 貼られた画像をそろえる。

## SNSの一覧で切り取られずに出る比(16:9)。
const SHEET_SIZE := Vector2(1280.0, 720.0)
const THEME_PATH := "res://resources/theme/main_theme.tres"
const POSE := preload("res://resources/sand_poses/sheet.tres")
const GAME_NAME := "砂時計アリーナ"
const SUMMARY := "%d枚    平均コスト %.1f"
const CODE_CAPTION := "デッキコード"
const CODE_HINT := "デッキ編集の「共有」で、このコードを読み込めます"
const MARGIN := 36.0
const NAME_BASE := 66.0
const NAME_PX := 40
const NAME_ROOM := 620.0
const NOTE_PX := 22
const NOTE_GAP := 24.0
const CODE_PX := 38
const CODE_GAP := 18.0
const SPREAD := Rect2(36.0, 96.0, 1208.0, 480.0)
const COLUMNS := 10
const GAP := Vector2(8.0, 10.0)
const FOOT_BASE := 684.0
const FOOT_PX := 26
const FOOT_NOTE_PX := 18
## 画面の細かさに関わらず、書き出す絵で札がにじまない細かさ。
const SHARPNESS := 1.0

var _land := SandScene.new()
var _spread := CardSpread.new()
var _face := Control.new()
var _deck_name := ""
var _summary := ""
var _code := ""


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size = SHEET_SIZE
	custom_minimum_size = SHEET_SIZE
	_land.unseen = true
	_face.size = SHEET_SIZE
	_face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_face.draw.connect(_draw_words)
	_spread.sharpness = SHARPNESS
	for part: Control in [_land, _face, _spread]:
		add_child(part)
	_spread.arrange(SPREAD, COLUMNS, GAP)


## `SubViewport` の中には画面のテーマが届かない。
func _ready() -> void:
	if theme == null:
		theme = load(THEME_PATH)


## 表の中身を差し替える。`code` は発行済みのときだけ渡す。
func show_deck(deck: Array, deck_name: String, code: String) -> void:
	_deck_name = deck_name
	_summary = SUMMARY % [deck.size(), DeckSlot.average(deck)]
	_code = code
	_land.show_pose(POSE, SandPalette.today(), SHEET_SIZE)
	_spread.show_cards(deck)
	_face.queue_redraw()


func _draw_words() -> void:
	var palette := SandPalette.today()
	var end := HORIZONTAL_ALIGNMENT_RIGHT
	var at := Vector2(MARGIN, NAME_BASE)
	var name_px := NAME_PX
	while SandText.title_width(_deck_name, name_px) > NAME_ROOM and name_px > NOTE_PX:
		name_px -= 1
	var wide := SandText.title(_face, _deck_name, at, name_px, palette.text)
	at.x += wide + NOTE_GAP
	SandText.line(_face, _summary, at, NOTE_PX, palette.soft)
	var right := SHEET_SIZE.x - MARGIN
	if not _code.is_empty():
		SandText.line(_face, _code, Vector2(right, NAME_BASE), CODE_PX, palette.accent, end)
		var left := right - SandText.width_of(_code, CODE_PX) - CODE_GAP
		var caption := Vector2(left, NAME_BASE)
		SandText.line(_face, CODE_CAPTION, caption, NOTE_PX, palette.soft, end)
		var hint := Vector2(SHEET_SIZE.x * 0.5, FOOT_BASE)
		var middle := HORIZONTAL_ALIGNMENT_CENTER
		SandText.line(_face, CODE_HINT, hint, FOOT_NOTE_PX, palette.ink, middle)
	SandText.title(_face, GAME_NAME, Vector2(MARGIN, FOOT_BASE), FOOT_PX, palette.ink, 1.0)
	var version := Vector2(right, FOOT_BASE)
	SandText.line(_face, GameVersion.display(), version, FOOT_NOTE_PX, palette.ink_soft, end)
