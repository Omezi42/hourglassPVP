class_name ShopPackTap
extends SandTap
## 右に小さく立つ弾の、押せる範囲と名前(GameDesign.md 21章「パック」)。器は `ShopPackStage` が動かす。

const REST_ALPHA := 0.86

var label := ""


func lift() -> float:
	return _hover * (1.0 - _press)


func _draw() -> void:
	var px := ShopPackStage.NAME_PX
	var color := Color(SandPalette.today().text, lerpf(REST_ALPHA, 1.0, _hover))
	var at := Vector2(size.x * 0.5, px * (0.5 + SandSlab.BASELINE) - ShopPackStage.LIFT * lift())
	SandText.line(self, label, at, px, color, HORIZONTAL_ALIGNMENT_CENTER)
