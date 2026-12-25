class_name SandDrift
extends TextureRect
## 窓の足元の、手前の砂。押す操作は砂のある所だけで受け、尾根より上の透明な所は奥の板へ通す
## (絵は尾根より上まで広がり、板の下の語とボタンに重なるため)。

var _ridge: SandFront
## 沈みきったときの絵の左上。尾根の高さは画面の座標で決まっているので、絵の中の座標へ直すのに使う。
var _rest := Vector2.ZERO


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	expand_mode = TextureRect.EXPAND_IGNORE_SIZE


func lay(picture: TextureRect, ridge: SandFront) -> void:
	texture = picture.texture
	position = picture.position
	size = picture.size
	_ridge = ridge
	_rest = picture.position


func _has_point(point: Vector2) -> bool:
	if not Rect2(Vector2.ZERO, size).has_point(point):
		return false
	var at := point + _rest
	return at.y >= _ridge.crest_at(at.x)
