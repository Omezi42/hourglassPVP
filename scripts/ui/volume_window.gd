class_name VolumeWindow
extends SandWindow
## 対局中のメニューから開く、音量だけの窓(GameDesign.md 9章「対局画面の見た目」)。溝はホームのメニューと共用。

const WIDE := 460.0
const CAPTION := 130.0


func _init() -> void:
	super()
	title = "音量"
	wide = WIDE


func _fill() -> void:
	add_dials(self)


## 効果音とBGMの溝を、窓の中身へ足す。
static func add_dials(window: SandWindow) -> void:
	_add_dial(window, "効果音", SoundBank.get_sfx_volume(), SoundBank.set_sfx_volume)
	_add_dial(window, "BGM", SoundBank.get_bgm_volume(), SoundBank.set_bgm_volume)


static func _add_dial(window: SandWindow, caption: String, now: float, store: Callable) -> void:
	var broad := window.room() - window.px(CAPTION)
	var dial := SandDial.new(now, window.px(UiPalette.T_BODY), broad, window.unit)
	dial.moved.connect(store)
	window.pair(caption, CAPTION, dial)
