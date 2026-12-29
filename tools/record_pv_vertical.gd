extends "res://tools/pv_film.gd"
## 紹介PVの縦(1080x1920)。空に見出しを置くため、対局の画面は相手の帯をHPだけにして砂丘を下げる。
## ずんだもんが読み上げる。画面の下の2割はYouTubeとXの部品に隠れるため、読ませるものを置かない。
##
##   python tools/make_pv.py tall

const SOLO_FOOT := Vector2(360.0, 880.0)
const SOLO_SCALE := 2.6
const SOLO_POSE := "res://tools/pv_pose_tall.tres"
const MATCH_POSE := "res://tools/pv_pose_tall_match.tres"
const FOE_FOOT := Vector2(172.0, 540.0)
const OWN_FOOT := Vector2(172.0, 872.0)
const PITCH := 188.0
const PIECE_SCALE := 1.36
const RAIL := Rect2(0.0, 596.0, 720.0, 84.0)
const FLIP_MARK := Rect2(0.0, 596.0, 250.0, 84.0)
const TURN_END := Rect2(458.0, 596.0, 262.0, 84.0)
const CLOCK := Rect2(356.0, 596.0, 80.0, 84.0)
const HAND_TOP := 946.0
## 使う枠だけを詰めて並べる。
const FOE_SLOTS := [2, 3, 4]
const OWN_SLOTS := [2, 3, 4]
## 見出しは空の上に残すため、寄っても相手のHPが見出しより下に来る所までにする。
const SHOTS := {
	"board": Vector3(360.0, 640.0, 1.0),
	"hp": Vector3(316.0, 561.0, 1.14),
	"hammer": Vector3(360.0, 640.0, 1.0),
	"aim": Vector3(316.0, 561.0, 1.14),
	"shield": Vector3(316.0, 561.0, 1.14),
	"crack": Vector3(316.0, 561.0, 1.14),
	"sand": Vector3(340.0, 578.0, 1.2),
	"win": Vector3(360.0, 640.0, 1.0),
	"end": Vector3(316.0, 561.0, 1.14),
}


func _solo_layout() -> ShortLayout:
	var made := ShortLayout.new()
	made.own_foot = SOLO_FOOT
	made.piece_scale = SOLO_SCALE
	made.stat_scale = STAT_SCALE
	made.label_scale = LABEL_SCALE
	made.pose_path = SOLO_POSE
	return made


func _match_layout() -> ShortLayout:
	var made := ShortLayout.new()
	made.foe_slots = FOE_SLOTS
	made.own_slots = OWN_SLOTS
	made.foe_foot = FOE_FOOT
	made.own_foot = OWN_FOOT
	made.foe_pitch = PITCH
	made.own_pitch = PITCH
	made.piece_scale = PIECE_SCALE
	made.stat_scale = STAT_SCALE
	made.label_scale = LABEL_SCALE
	made.rail_rect = RAIL
	made.flip_mark_rect = FLIP_MARK
	made.turn_end_rect = TURN_END
	made.clock_rect = CLOCK
	made.hand_top = HAND_TOP
	made.pose_path = MATCH_POSE
	return made


func _dress_match() -> void:
	_place_bands()
	_hide_empty(match_screen._foe_slots, FOE_SLOTS)
	_hide_empty(match_screen._own_slots, OWN_SLOTS)


func _shots() -> Dictionary:
	return SHOTS
