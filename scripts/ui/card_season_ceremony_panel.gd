class_name CardSeasonCeremonyPanel
extends SandWindow
## 月初に1回だけ開く、前のシーズンの締めくくり(GameDesign.md 28章)。いちばん上まで登った段位のメダルを見せる。
##
## `RankProgress.ensure_current_season()` が `transitioned: true` を返したときだけ開く(初めてランクマッチに
## 触れる人へ、何もしていない段位を讃えないため)。

const WIDE := 560.0
const TITLE := "前のシーズンの成績"
const NOTE := "いちばん上まで登った段位です"
const RESTART := "新しいシーズンはブロンズ1から始まります"
const GO := "次のシーズンへ"
const TIER_PX := 34
const REWARD_PX := 22
const MEDAL := 62.0
const MEDAL_BOX := 142.0
const POP_SECONDS := 0.42
const POP_DELAY := 0.16
const POP_FROM := 0.6

var _tier := RankRules.INITIAL_TIER
var _reward := 0


func _init() -> void:
	super()
	title = TITLE
	wide = WIDE


## `result` は `RankProgress.ensure_current_season()` の戻り値をそのまま渡す。
func open(result: Dictionary) -> void:
	_tier = str(result.get("peak_tier", RankRules.INITIAL_TIER))
	_reward = int(result.get("reward", 0))
	rise()


func _fill() -> void:
	hide_close()
	var medal := Control.new()
	medal.custom_minimum_size = Vector2(room(), px(MEDAL_BOX))
	medal.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var shape := PaintedShape.new(_paint_medal)
	shape.position = medal.custom_minimum_size * 0.5
	medal.add_child(shape)
	body.add_child(medal)
	_pop(shape)
	var middle := HORIZONTAL_ALIGNMENT_CENTER
	var tier := say(RankRules.display_name(_tier), TIER_PX)
	tier.heading = true
	tier.align = middle
	say(NOTE, CAPTION_PX, true).align = middle
	if _reward > 0:
		var reward := say("+" + CurrencyRules.label_text(_reward), REWARD_PX)
		reward.align = middle
		reward.color = SandPalette.today().accent
	say(RESTART, CAPTION_PX, true).align = middle
	set_go(GO, close)


func _paint_medal(shape: PaintedShape) -> void:
	var palette := SandPalette.today()
	var glow := Color(palette.accent, 0.35)
	UiKit.glow(shape.get_canvas_item(), Vector2.ZERO, Vector2.ONE * MEDAL * 1.6 * unit, glow)
	var font := SandText.title_font(_tier)
	RankMedal.draw_medal(shape, Vector2.ZERO, MEDAL * unit, _tier, font)


## 板が立ち上がったあとに、メダルが打たれる。
func _pop(shape: PaintedShape) -> void:
	if is_open():
		return
	shape.scale = Vector2.ONE * POP_FROM
	shape.modulate.a = 0.0
	var tween := shape.create_tween().set_parallel(true)
	var pop := tween.tween_property(shape, "scale", Vector2.ONE, POP_SECONDS)
	pop.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).set_delay(POP_DELAY)
	tween.tween_property(shape, "modulate:a", 1.0, POP_DELAY).set_delay(POP_DELAY)
