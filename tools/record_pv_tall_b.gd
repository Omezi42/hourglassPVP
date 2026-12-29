extends "res://tools/record_pv_vertical.gd"
## 紹介PVの縦の、並べ方を変えた案(1080x1920・約15秒)。盤面と「このターンで勝てる?」から始め、1手ずつ答えていき、
## 相手のHPが0になった所へ題字を重ねて終わる。台本は `pv_narration_b.json`。
##
##   python tools/make_pv.py tall_b

const PLAY_NOTE := "ブラウザで無料で遊べます"
const TITLE_PX := 104
const PLAY_NOTE_PX := 54
## となりの駒との間へ収める、数字の名前の大きさとあき。
const NARROW_TAG_PX := 24
const NARROW_TAG_GAP := 6.0


func _prepare() -> void:
	await _prepare_match()


## 1. 問い。言い終わるまでに、ハンマーを置いて守りを狙う。
func _cut_ask(index: int, at: float) -> void:
	_enter_match()
	_open(index)
	_frame(_shots()["hp"])
	await _warm_up()
	_roll(at)
	await until(at + 0.3)
	_look("board", 0.9)
	await until(at + 1.1)
	finger.appear(match_screen.hand_card_center(HAND.find("hammer")))
	await until(at + 1.3)
	finger.press()
	await finger.glide(_body(false, HAMMER_SLOT), 0.60)
	await wait(0.15)
	_look("aim", 0.7)
	await finger.glide(_body(true, GUARD_SLOT), 0.50)
	await until(_end_of("ask"))
	finger.release()
	finger.leave()


## 2. ガードが砕ける。
func _cut_first(index: int, _at: float) -> void:
	_open(index)
	await settle()


## 3. 反転権の粒をシールドへ重ねる。数字に名前を添えて、入れ替わるものを読めるようにする。
func _cut_rule(index: int, at: float) -> void:
	_open(index)
	_look("shield", 0.6)
	finger.appear(_grain())
	await until(at + 0.65)
	ink.tag_px = NARROW_TAG_PX
	_tag_stats(view_at(FOE, SHIELD_SLOT), NARROW_TAG_GAP)
	await until(at + 0.8)
	finger.press()
	await finger.glide(_body(true, SHIELD_SLOT), 1.1)


## 4. 離すと入れ替わり、体力0になって砕ける。
func _cut_crack(index: int, at: float) -> void:
	_show_head(_cuts[index])
	_speak(index)
	await until(at + 0.70)
	ink.tags = []
	finger.release()
	finger.leave()


## 5. サンドを引いて返す。
func _cut_grow(index: int, at: float) -> void:
	_open(index)
	_look("sand", 0.7)
	await settle()
	var grab := _body(false, SAND_SLOT)
	finger.appear(grab)
	await until(at + 0.75)
	finger.press()
	await finger.glide(grab + Vector2(0.0, PULL), 0.85)
	finger.release()
	finger.leave()


## 6. 相手のHPへ引いて離す。当たった所で題字を重ねる。
func _cut_win(_index: int, at: float) -> void:
	_look("win", 0.5)
	await settle()
	var grab := _body(false, SAND_SLOT)
	finger.appear(grab)
	await until(at + 0.2)
	finger.press()
	await finger.glide(_foe_hp(), 0.55)
	await until(at + 1.2)
	finger.release()
	finger.leave()
	_look("end", 0.8)
	await until_foe_hp(0)
	ink.head = []
	ink.set_head([[ink.BRAND, TITLE_PX, true], [PLAY_NOTE, PLAY_NOTE_PX, false]])
	ink.credit = true
