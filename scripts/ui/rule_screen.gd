class_name RuleScreen
extends LearnPager
## 遊び方(GameDesign.md 16章)。左(縦は下)の砂丘に本物の砂時計が立ち、ページの中身を1度やって見せる。
##
## 順に読ませる導線(板の「次へ」)と、あとから1点だけ調べに戻る導線(砂の章の字)の両方を持つ。

signal words_requested
signal guide_requested

const TITLE := "遊び方"
const WORDS := "キーワード辞書"
const GUIDE := "画面の見かた"
const AGAIN := "もう一度見る"
const AGAIN_AT := Vector2(704.0, 430.0)
const PORTRAIT_AGAIN_AT := Vector2(40.0, 462.0)
const AGAIN_PX := Vector2i(19, 24)
## 盤面と言葉のページでは、日が砂丘の向こうへ沈む(字と盤面に日が重ならないように)。
const DISC_SECONDS := 0.45
const DISC_BELOW := 60.0
## 言葉の行。言葉の欄の幅と、行の間(字の大きさに対する比)。
const WORD_ROOM := 3.0
const WORD_GAP := 0.55

var _stage := LessonStage.new()
var _again := SandWord.make(AGAIN, SandWord.On.NIGHT)
var _disc_home := Vector2.ZERO
var _disc_tween: Tween


func _init() -> void:
	super("lesson", TITLE)
	_view.ledge(0).add_child(_stage)
	_view.ledge(0).move_child(_stage, 0)
	_link(GUIDE, guide_requested)
	_link(WORDS, words_requested)
	_again.pressed.connect(_stage.replay)
	face.add_child(_again)


func _plan_of(to_portrait: bool) -> Plan:
	var plan := Plan.new()
	if to_portrait:
		upright(plan)
		plan.heading_at = Vector2(40.0, 172.0)
		plan.heading_px = 40
		plan.body_px = 25
		plan.body_drop = 14.0
		plan.room = 648.0
	return plan


func _words() -> Array[String]:
	return RulePages.titles()


func _count() -> int:
	return RulePages.pages().size()


func _word_of(at: int) -> int:
	return RulePages.pages()[at]["chapter"]


func _first_of(word: int) -> int:
	return RulePages.first_page_of(word)


func _heading() -> String:
	return RulePages.pages()[page]["heading"]


func _body() -> String:
	return RulePages.pages()[page].get("body", "")


func _next_name() -> String:
	return RulePages.pages()[page + 1]["heading"]


func _show_page(way: int) -> void:
	_stage.show_page(RulePages.pages()[page], way != 0)
	_again.visible = _stage.moves()
	_move_disc(way != 0)


func _move_disc(lively: bool) -> void:
	var act: LessonStage.Act = RulePages.pages()[page]["act"]
	var pose := SandLand.pose(_pose_name)
	var goal := _disc_home
	if act == LessonStage.Act.BOARD or act == LessonStage.Act.WORDS:
		goal.y = pose.horizon + pose.disc_radius + DISC_BELOW
	if _disc_tween != null and _disc_tween.is_valid():
		_disc_tween.kill()
	if not lively or pose.disc_at == goal:
		SandLand.move_disc(_pose_name, goal)
		return
	_disc_tween = create_tween()
	_disc_tween.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	var place := func(at: Vector2) -> void: SandLand.move_disc(_pose_name, at)
	_disc_tween.tween_method(place, pose.disc_at, goal, DISC_SECONDS)


func _compose() -> void:
	var home := SandLand.POSE_PATH % (_pose_name + (SandLand.PORTRAIT if portrait else ""))
	_disc_home = (load(home) as SandPose).disc_at
	var plan := LessonStage.portrait_plan() if portrait else LessonStage.Plan.new()
	_stage.arrange(plan, SandLand.ground_of(_pose_name, 0))
	var at := PORTRAIT_AGAIN_AT if portrait else AGAIN_AT
	var reach := Vector2(12.0, 26.0) if portrait else SandWord.REACH
	_again.place(at, AGAIN_PX[int(portrait)], HORIZONTAL_ALIGNMENT_LEFT, reach)
	super()


func _paint_text(shape: PaintedShape) -> void:
	super(shape)
	var words: Array = RulePages.pages()[page].get("words", [])
	var palette := SandPalette.today()
	var px := _plan.body_px
	var at := Vector2(_plan.heading_at.x, _body_top())
	for keyword: int in words:
		var meaning: Array = CardWords.MEANING[keyword]
		SandText.line(shape, meaning[0], at, px, palette.accent)
		var broad := px * WORD_ROOM
		for row in SandText.paragraph(CardWords.plain(meaning[1]), px, _plan.room - broad):
			SandText.line(shape, row, at + Vector2(broad, 0.0), px, palette.soft)
			at.y += px * _plan.body_leading
		at.y += px * WORD_GAP
