class_name TagSample
extends Control
## 対局の名札(アイコン・称号・名前・体力)だけの見本(GameDesign.md 14章・21章)。対局と同じ `MatchInfoBand` を切り抜いて映す。
## 専用に描いた見本は、実際の名札と形が食い違うため。

## 名札のうち、見せる範囲(帯の左上から)。右端の山札とマナは映さない。
const TAG := Rect2(6.0, 10.0, 318.0, 114.0)

## 帯は画面の上の位置で組まれるので、受け皿のほうをずらして名札だけを映す。
var _slip := Control.new()
var _band := MatchInfoBand.new()


func _init() -> void:
	for part: Control in [self, _slip, _band]:
		part.mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true
	size = TAG.size
	_slip.add_child(_band)
	add_child(_slip)


## `ground` は下の砂。`name` が空なら、対局と同じく「あなた」と出る。
func write(ground: SandGround, name: String, title_id: String, icon_id: String) -> void:
	_band.place(MatchBandPlan.own(false), ground.text, ground.text_soft)
	_slip.position = -_band.position - TAG.position
	_band.display_name = name
	_band.title_id = title_id
	_band.icon_id = icon_id
	_band.show_full_hp()
	_band.queue_redraw()
