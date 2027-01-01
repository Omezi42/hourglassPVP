extends Control
## カードの能力の実演(CardEffectPreview)を動画の素材フレームとして書き出す。
## 図鑑で動いているもの(本物の対局画面の切り抜き)をそのまま録るため、ゲーム内と実演が食い違わない。
##
## 実行(固定デルタで書き出すため --write-movie と --fixed-fps を必ず付ける):
##   godot --path . --write-movie scratchpad/fx/f.png --fixed-fps 30
##     res://tools/record_effect_video.tscn -- scratchpad/fx/info.txt poison drill
##
## 1つ目の引数のファイルへ、1行目に切り抜く矩形(WxH+X+Y)、2行目から録り終えたカードを
## 「id 始まりのコマ 終わりのコマ」で書く。続けて録るのは、起動の待ちを枚数ぶん払わないため。
## MP4への変換は tools/discord/build_effect_video.sh が行う。

## 実演の幅。高さは盤面の切り抜きの比率から決める。盤面の数字が読める大きさにしてある。
const PREVIEW_WIDTH := 960.0
## 実演が枠へ最初の絵を映すまでに要るフレーム数(それより前は灰色の空のコマ)。
const WARMUP_FRAMES := 3

var _preview: CardEffectPreview


func _ready() -> void:
	theme = load("res://resources/theme/main_theme.tres")
	anchor_right = 1.0
	anchor_bottom = 1.0
	var args := OS.get_cmdline_user_args()
	SoundBank.ensure_ready(self)

	_preview = CardEffectPreview.new()
	add_child(_preview)
	_preview._ensure_screen()
	var crop := _preview._crop()
	var preview_size := Vector2(PREVIEW_WIDTH, PREVIEW_WIDTH * crop.size.y / crop.size.x).floor()
	_preview.custom_minimum_size = preview_size
	_preview.size = preview_size
	_preview.position = ((Vector2(1280.0, 720.0) - preview_size) * 0.5).floor()
	var file := FileAccess.open(args[0], FileAccess.WRITE)
	file.store_line(
		"%dx%d+%d+%d" % [preview_size.x, preview_size.y, _preview.position.x, _preview.position.y]
	)
	for id in args.slice(1):
		var card: CardData = CardLibrary.find_by_id(id)
		if card == null:
			push_error("カードが見つかりません: %s" % id)
			continue
		await _bake_stills(card)
		_preview.show_card(card)
		# 実演の局面は次のフレームで組まれ、その次で初めて枠へ映る。それより前のコマを録らない。
		await _pass_frames()
		var start := Engine.get_frames_drawn()
		await _preview.cycle_finished
		file.store_line("%s %d %d" % [id, start, Engine.get_frames_drawn()])
		file.flush()
		_preview.clear()
	get_tree().quit()


## 絵は頼んでから1コマに1枚ずつ焼かれる。録り始めに手札などの絵が抜けないよう、全段の局面を先に組んで焼いておく。
func _bake_stills(card: CardData) -> void:
	_preview._card = card
	for kind in CardEffectPlan.kinds(card):
		_preview._lay(kind)
		await _pass_frames()
		await StillBaker.finish()


func _pass_frames() -> void:
	for i in WARMUP_FRAMES:
		await RenderingServer.frame_post_draw
