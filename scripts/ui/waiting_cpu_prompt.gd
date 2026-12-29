class_name WaitingCpuPrompt
extends SandWindow
## 待っているあいだのCPU戦の最中に、ほかの人が待機に入ったことを知らせる窓(GameDesign.md 11章)。

signal match_pressed
signal continue_pressed

const WIDE := 600.0
const TITLE := "対戦相手が見つかりました"
const NOTE := "対戦へ進むと、いまのCPU戦は記録に残さず終わります。"
const NOTE_PX := 18
const GO := "対戦へ進む"
const STAY := "このままCPUと続ける"


func _init() -> void:
	super()
	title = TITLE
	wide = WIDE


func open() -> void:
	rise()


func _fill() -> void:
	hide_close()
	say(NOTE, NOTE_PX)
	set_side(STAY, continue_pressed.emit)
	set_go(GO, match_pressed.emit)


## 板の外を押しても、下へ払っても閉じない(対局の指し手と間違えて、相手を逃さないため)。
func can_leave() -> bool:
	return false
