class_name PvCurtain
extends ColorRect
## 録画の台本で画面を差し替えるときの幕(ゲーム本体の画面の移り変わりには使わない)。

const COVER_SECONDS := 0.35
const REVEAL_SECONDS := 0.45


func _init() -> void:
	color = SandPalette.today().plate_low
	anchor_right = 1.0
	anchor_bottom = 1.0
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	modulate.a = 0.0


func cover() -> void:
	await _to(1.0, COVER_SECONDS)


func reveal() -> void:
	await _to(0.0, REVEAL_SECONDS)


func _to(alpha: float, seconds: float) -> void:
	var tween := create_tween()
	tween.tween_property(self, "modulate:a", alpha, seconds)
	await tween.finished
