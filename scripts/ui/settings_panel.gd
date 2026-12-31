class_name SettingsPanel
extends SandWindow
## メニューの窓。音量・文字の大きさ・演出の長さと、公式の窓口、素材のクレジット(GameDesign.md 9章)。
## 効果音とBGMは別々に決められる(BGMだけ切って操作音は残す、という遊び方のため)。

## 公式の窓口。Discordは11章の募集通知と同じサーバー。
const OFFICIAL_LINKS := [
	{
		"emblem": UiPaint.Emblem.DISCORD,
		"name": "Discord",
		"url": "https://discord.gg/5dprcdtyQS",
	},
	{
		"emblem": UiPaint.Emblem.X,
		"name": "X",
		"url": "https://x.com/sunadokei_arena",
	},
	{
		"emblem": UiPaint.Emblem.YOUTUBE,
		"name": "YouTube",
		"url": "https://www.youtube.com/channel/UCl9x379YCy7HsSncs006oWg",
	},
]
const WIDE := 500.0
const CAPTION := VolumeWindow.CAPTION
const TEXT_SIZES := ["標準", "大"]
const SHORT_FX := ["切", "入"]
const LINKS := "公式"
const CREDITS := "クレジット"

var _credits := CreditsWindow.new()


func _init() -> void:
	super()
	title = "メニュー"
	wide = WIDE


func _ready() -> void:
	super()
	add_child(_credits)


func open() -> void:
	rise()


func _fill() -> void:
	VolumeWindow.add_dials(self)
	_add_choice("文字の大きさ", TEXT_SIZES, TextSize.is_large(), TextSize.set_large)
	_add_choice("演出を短く", SHORT_FX, ShortFx.is_on(), ShortFx.set_on)
	gap(4.0)
	var links := HBoxContainer.new()
	links.add_theme_constant_override("separation", 0)
	var broad := (room() - px(CAPTION)) / OFFICIAL_LINKS.size()
	for link: Dictionary in OFFICIAL_LINKS:
		var mark := LinkMark.new(link["emblem"], link["name"], broad, unit)
		mark.pressed.connect(OS.shell_open.bind(link["url"]))
		links.add_child(mark)
	pair(LINKS, CAPTION, links)
	set_side(CREDITS, _credits.open)


## 2つから選ぶ行。右が「入」にあたる。
func _add_choice(caption: String, labels: Array, on: bool, store: Callable) -> void:
	var picked := func(index: int) -> void: store.call(index == 1)
	pair(caption, CAPTION, words(labels, 1 if on else 0, CAPTION, picked))
