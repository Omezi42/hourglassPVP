class_name SkyMotes
extends Control
## 空にまばらに舞う砂粒(GameDesign.md 9章)。字より奥に置く。1度だけ描き、動きはシェーダーが出す。

const SHADER := preload("res://resources/shaders/sand/motes.gdshader")
const COUNT := 42
const SIZE := Vector2(1.4, 3.2)
## 種を固定し、開くたびに同じ散らばりから始める(撮影の比較のため)。
const SEED := 20261105


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var paint := ShaderMaterial.new()
	paint.shader = SHADER
	material = paint


func spread(area: Vector2) -> void:
	size = area
	(material as ShaderMaterial).set_shader_parameter("area", area)
	queue_redraw()


func _draw() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = SEED
	var color := SandPalette.today().accent
	for i in COUNT:
		var half := rng.randf_range(SIZE.x, SIZE.y) * 0.5
		var seat := Vector2(rng.randf(), rng.randf())
		draw_primitive(
			PackedVector2Array(
				[
					Vector2(-half, -half),
					Vector2(half, -half),
					Vector2(half, half),
					Vector2(-half, half)
				]
			),
			PackedColorArray([color, color, color, color]),
			PackedVector2Array([seat, seat, seat, seat])
		)
