extends "res://tools/pv_film.gd"
## 紹介PVの横(1920x1080)。対局の場面は、遊ぶときの横の画面のまま。読み上げは無く、曲と効果音だけ。
##
##   python tools/make_pv.py wide

const WIDE_FRAME := Vector2i(1920, 1080)
const WIDE_STAGE := Vector2i(1280, 720)
const WIDE_POSE := "res://tools/pv_pose.tres"
const HEAD_PX := 62
const HEAD_STRONG_PX := 74
const MATCH_HEAD_PX := 46
const MATCH_HEAD_STRONG_PX := 54
const SOLO_FOOT := Vector2(880.0, 610.0)
const SOLO_SCALE := 2.7
## 見出しが手番の板に掛からないよう、板の上端が見出しより下に来る所へ寄る。
const SHOTS := {
	"board": Vector3(640.0, 360.0, 1.0),
	"hp": Vector3(640.0, 212.0, 1.7),
	"hammer": Vector3(600.0, 392.0, 1.3),
	"aim": Vector3(600.0, 278.0, 1.3),
	"shield": Vector3(492.0, 278.0, 1.3),
	"crack": Vector3(600.0, 262.0, 1.4),
	"sand": Vector3(690.0, 334.0, 1.6),
	"win": Vector3(640.0, 300.0, 1.2),
	"end": Vector3(640.0, 212.0, 1.7),
}


class WideLayout:
	extends ShortLayout

	func _init() -> void:
		var base := CardMatchLayout._make_landscape()
		for entry in base.get_property_list():
			if int(entry["usage"]) & PROPERTY_USAGE_SCRIPT_VARIABLE:
				set(entry["name"], base.get(entry["name"]))


## 枠を詰めずに、遊ぶときと同じ場所へ置く配置。
class PlainLayout:
	extends WideLayout

	func slot_foot(opponent: bool, slot: int) -> Vector2:
		var first := foe_foot if opponent else own_foot
		return first + Vector2(slot * row_pitch(opponent), 0.0)


func _build_stage() -> void:
	super._build_stage()
	ink.wide = true


func _portrait() -> bool:
	return false


func _frame_size() -> Vector2i:
	return WIDE_FRAME


func _stage_size() -> Vector2i:
	return WIDE_STAGE


func _song_level() -> float:
	return 1.0


func _solo_layout() -> ShortLayout:
	var made := WideLayout.new()
	made.own_foot = SOLO_FOOT
	made.piece_scale = SOLO_SCALE
	made.stat_scale = STAT_SCALE
	made.label_scale = LABEL_SCALE
	made.pose_path = WIDE_POSE
	return made


func _match_layout() -> ShortLayout:
	return PlainLayout.new()


func _shots() -> Dictionary:
	return SHOTS


func headline(text: String, _strong_px := STRONG_PX) -> void:
	var rows := text.split("\n", false)
	var plain := MATCH_HEAD_PX if ink.in_match else HEAD_PX
	var strong := MATCH_HEAD_STRONG_PX if ink.in_match else HEAD_STRONG_PX
	var made := []
	for i in rows.size():
		var last := i == rows.size() - 1 and rows.size() > 1
		made.append([rows[i], strong if last else plain, last])
	ink.set_head(made)
