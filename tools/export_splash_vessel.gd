extends "res://tools/export_share_art.gd"
## 起動画面に立つサンドの砂時計を大きく書き出す(Architecture.md 4.6節)。`tools/discord/build_splash.py` が呼ぶ。
##
## 実行: godot --path . --script tools/export_splash_vessel.gd -- --out=(フォルダ)

const SPLASH_CARD := "sand"
## 起動画面へ貼る大きさ(440×560)の2倍。縮めて貼ると輪郭がなめらかになる。
const SPLASH_SIZE := Vector2i(880, 1120)


func _cards() -> Array[CardData]:
	return super().filter(func(card: CardData) -> bool: return card.id == SPLASH_CARD)


func _size() -> Vector2i:
	return SPLASH_SIZE
