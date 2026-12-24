extends SceneTree
## 共有リンクの画像が貼る絵を書き出す(Architecture.md 10.21節)。`build_share_art.py` が呼ぶ。
## 器は砂が落ちかけた姿、砂術は紋章の白い影。どちらも地は透ける(色には不透明度が掛かったまま)。
##
## 実行(実際に描いた画素を読むため --headless は付けない):
##   godot --path . --script tools/export_share_art.gd -- --out=(フォルダ)

const PaletteTable := preload("res://tools/palette_table.gd")
## 器の絵の大きさ(HourglassForms.BOX の 0.8 倍)。画像の中でいちばん大きい器より少し大きい。
const SIZE := Vector2i(352, 448)
const MARK_SCALE := 0.5
## 攻撃力の側へ落ちている砂の割合(wiki/js/dunes.js の RESTING_SHARE と同じ姿)。
const FALLEN_SHARE := 0.4
const WAIT_FRAMES := 2

var _out := ""
var _palettes := {}
var _view := SubViewport.new()
var _vessel := HourglassVessel.new()


func _init() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):
			_out = arg.trim_prefix("--out=")
	_view.size = _size()
	_view.transparent_bg = true
	_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(_view)
	_vessel.position = (
		Vector2(_size()) * Vector2(0.5, HourglassForms.FOOT_Y / HourglassForms.BOX.y)
	)
	_view.add_child(_vessel)
	call_deferred("_run")


func _run() -> void:
	var vessels := 0
	var missing := 0
	for card in _cards():
		var form := HourglassForms.form(card.id)
		if form == null:
			missing += 1
			continue
		_note(card)
		_save(card.id, _mark(form) if card.is_spell else await _shoot(card))
		vessels += int(not card.is_spell)
	_write_table()
	print("share art: %d vessels, %d cards without a form" % [vessels, missing])
	quit()


func _cards() -> Array[CardData]:
	return CardLibrary.all_cards()


func _size() -> Vector2i:
	return SIZE


func _mark_scale() -> float:
	return MARK_SCALE


## 下の部屋へ落ちている砂。
func _fallen(card: CardData) -> int:
	return roundi(card.total_sand * FALLEN_SHARE)


## 画像を描く側が絵と一緒に要るものを控える。
func _note(card: CardData) -> void:
	if not card.is_spell:
		_palettes[card.id] = PaletteTable.of_card(card.id)


func _write_table() -> void:
	_write_json("palettes.json", {"cost": PaletteTable.hex(SandPalette.cost), "cards": _palettes})


func _write_json(file_name: String, table: Dictionary) -> void:
	var file := FileAccess.open(_out.path_join(file_name), FileAccess.WRITE)
	file.store_string(JSON.stringify(table, " ") + "\n")
	file.close()


func _shoot(card: CardData) -> Image:
	_vessel.show_form(card.id, _size().y, _size().y)
	var attack := _fallen(card)
	_vessel.pour_stats(card.total_sand - attack, attack, card.total_sand)
	for i in WAIT_FRAMES:
		await process_frame
	await RenderingServer.frame_post_draw
	return _view.get_texture().get_image()


func _mark(form: HourglassFormData) -> Image:
	var image := Image.new()
	image.load_svg_from_string(form.svg(HourglassForms.MARK), _mark_scale())
	image.premultiply_alpha()
	return image


func _save(card_id: String, image: Image) -> void:
	image.save_png(_out.path_join(card_id + ".png"))
